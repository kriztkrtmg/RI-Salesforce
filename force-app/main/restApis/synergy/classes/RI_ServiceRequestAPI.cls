@SuppressWarnings('PMD.CognitiveComplexity, PMD.NcssMethodCount')
@RestResource(urlMapping='/v1/service-request/*')
global without sharing class RI_ServiceRequestAPI {
	private static final String SERVICE_REQUEST_RECORD_TYPE = 'Service_Request_Task';
	private static final String SERVICE_REQUEST_ASSIGNMENT_TEMPLATE = 'SR_Assignment';
	private static final String SERVICE_REQUEST_SUBMISSION_TEMPLATE = 'SR_Submission_Producer';

	// Expose this as a RESTful endpoint
	@HttpPost
	global static void doPost() {
		// Log the incoming request body for debugging
		String requestBody = RestContext.request.requestBody.toString();
		Logger.info('Create Service Request called: ' + requestBody);

		// Deserialize the request body into a single instance of RI_ServiceRequestDto
		RI_ServiceRequestDto requestWrapper = (RI_ServiceRequestDto) JSON.deserialize(
			requestBody,
			RI_ServiceRequestDto.class
		);

		// Create the response DTO
		RI_ServiceRequestResponseDto response = new RI_ServiceRequestResponseDto();

		try {
			// Call the existing service request logic from the controller method
			String taskId = createServiceRequest(requestWrapper);

			// Set response as success and provide the Task ID in the response
			response.success = true;
			response.id = taskId;
			response.error = null;
			RestContext.response.statusCode = 200;
		} catch (Exception ex) {
			// Handle any errors during task creation
			Logger.error(ex.getMessage(), ex);
			response.success = false;
			response.id = null;
			response.error = ex.getMessage();
			// Set proper status code based on error type
			if (ex instanceof HandledException) {
				RestContext.response.statusCode = 400; // Bad request or business validation error
			} else {
				RestContext.response.statusCode = 500; // Internal server error
			}
		}

		// Set the response body manually using RestContext
		RestContext.response.addHeader('Content-Type', 'application/json');
		RestContext.response.responseBody = Blob.valueOf(JSON.serialize(response));
	}

	// Existing createServiceRequest logic modified to return Task ID
	public static String createServiceRequest(RI_ServiceRequestDto serviceRequest) {
		try {
			VRNA__Policy__c policy = getRecordById(serviceRequest.associatedId);
			if (policy == null) {
				throw new HandledException(
					'Unable to find policy record with the given id: ' + serviceRequest.associatedId
				);
			}

			RI_ServiceRequestAssignmentHelper.initializeAssignmentRules();
			RI_ServiceRequestAssignmentHelper assignmentMap = RI_ServiceRequestAssignmentHelper.getAssignmentInfo(
				serviceRequest.serviceType,
				serviceRequest.serviceSubType
			);

			// Fetch CSR Queue
			ID csrQueueId = [SELECT Id FROM Group WHERE DeveloperName = 'CSR_Queue' AND Type = 'Queue' LIMIT 1].Id;

			// Pre-check owner availability
			Boolean isCsrAvailable = policy.Customer_Service_Representative__c != null && 
									policy.Customer_Service_Representative__r.IsActive;
			Boolean isAmAvailable = policy.VRNA__Account_Manager__c != null && 
									policy.VRNA__Account_Manager__r.IsActive;
			Boolean isProducerAvailable = policy.VRNA__Primary_Producer__c != null && 
										policy.VRNA__Primary_Producer__r.IsActive;

			// Initialize owner
			ID ownerId;

			switch on assignmentMap.assignment {
				when 'CSR' {
					ownerId = isCsrAvailable ? policy.Customer_Service_Representative__c :
							isAmAvailable ? policy.VRNA__Account_Manager__c :
												csrQueueId;
				}
				when 'AM' {
					ownerId = isAmAvailable ? policy.VRNA__Account_Manager__c :
							isCsrAvailable ? policy.Customer_Service_Representative__c :
												csrQueueId;
				}
				when 'Producer' {
					ownerId = isProducerAvailable ? policy.VRNA__Primary_Producer__c : csrQueueId;
				}
				when else {
					ownerId = csrQueueId; // fallback if assignment type is unknown
				}
			}

			// Create Task record
			Task newTask = new Task();
            newTask.RecordTypeId = Schema.SObjectType.Task.getRecordTypeInfosByDeveloperName().get(SERVICE_REQUEST_RECORD_TYPE).getRecordTypeId();
            newTask.Type = 'Service Request - ' + serviceRequest.serviceType;
            newTask.Subject = 'SR - ' + serviceRequest.serviceType + 
                            (serviceRequest.serviceSubType != 'N/A' ? '/' + serviceRequest.serviceSubType : '') + ' : ' + policy.Name;
            newTask.Service_Request_Type__c = serviceRequest.serviceType;
            newTask.Sub_Type__c = serviceRequest.serviceSubType;
            newTask.Additional_Details__c = serviceRequest.additionalDetails;
            newTask.WhatId = serviceRequest.associatedId;
            newTask.Priority = assignmentMap.priority;
            newTask.ActivityDate = Date.today().addDays(assignmentMap.slaHours / 24);
            newTask.OwnerId = ownerID;
            newTask.Policy__c = serviceRequest.associatedId;

            // Conditionally set the fields
            if (String.isNotBlank(serviceRequest.cancellationReason)) {
                newTask.Cancellation_Reason__c = serviceRequest.cancellationReason;
            }
            if (serviceRequest.cancellationDate != null) {
                newTask.Cancellation_Date__c = serviceRequest.cancellationDate;
            }

            insert newTask;

			// Insert related Drivers
			List<SR_Driver__c> driverRecords = new List<SR_Driver__c>();
			if (serviceRequest.drivers != null) {
				for (RI_ServiceRequestDto.DriverWrapper d : serviceRequest.drivers) {
					if (d != null) {
                        SR_Driver__c driver = new SR_Driver__c(Related_Task__c = newTask.Id);
                        if (d.firstName != null) {driver.First_Name__c = d.firstName;}
                        if (d.lastName != null) {driver.Last_Name__c = d.lastName;}
                        if (d.dateOfBirth != null) {driver.Date_of_Birth__c = d.dateOfBirth;}
                        if (d.licenceNumber != null) {driver.License_Number__c = d.licenceNumber;}
                        if (d.licencedDate != null) {driver.Licensed_Date__c = d.licencedDate;}
                        driverRecords.add(driver);
                    }
				}
			}
			if (!driverRecords.isEmpty()) {
				insert driverRecords;
			}
	
			// Insert related Vehicles
			List<SR_Vehicle__c> vehicleRecords = new List<SR_Vehicle__c>();
			if (serviceRequest.vehicles != null) {
				for (RI_ServiceRequestDto.VehicleWrapper v : serviceRequest.vehicles) {
					if (v != null) {
                        SR_Vehicle__c vehicle = new SR_Vehicle__c(Related_Task__c = newTask.Id);
                        if (v.vin != null) {vehicle.VIN__c = v.vin;}
                        if (v.year != null) {vehicle.Year__c = v.year;}
                        if (v.make != null) {vehicle.Make__c = v.make;}
                        if (v.model != null) {vehicle.Model__c = v.model;}
                        vehicleRecords.add(vehicle);
        }
				}
			}
			if (!vehicleRecords.isEmpty()) {
				insert vehicleRecords;
			}

			// Return the Task ID after task creation
			return newTask.Id;
		} catch (Exception ex) {
			Logger.error(ex.getMessage(), ex);
			throw new HandledException('Failed to create Service Request: ' + ex.getMessage());
		}
	}

	// Helper method to get the policy by ID
	public static VRNA__Policy__c getRecordById(Id recordId) {
		if (recordId == null) {
			return null;
		}
		return [
			SELECT
				Id,
				Name,
				VRNA__Primary_Producer__c,
				VRNA__Primary_Producer__r.IsActive,
				VRNA__Account_Manager__c,
				VRNA__Account_Manager__r.IsActive,
				Customer_Service_Representative__c,
				Customer_Service_Representative__r.IsActive
			FROM VRNA__Policy__c
			WHERE Id = :recordId
			LIMIT 1
		];
	}
}
