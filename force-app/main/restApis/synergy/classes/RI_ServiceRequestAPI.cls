@SuppressWarnings('PMD.CognitiveComplexity')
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
			Task newTask = new Task(
				RecordTypeId = Schema.SObjectType.Task.getRecordTypeInfosByDeveloperName()
					.get(SERVICE_REQUEST_RECORD_TYPE)
					.getRecordTypeId(),
				Type = 'Service Request - ' + serviceRequest.serviceType,
				Subject = 'SR - ' +
					serviceRequest.serviceType +
					(serviceRequest.serviceSubType != 'N/A' ? '/' + serviceRequest.serviceSubType : '') +
					' : ' +
					policy.Name,
				Service_Request_Type__c = serviceRequest.serviceType,
				Sub_Type__c = serviceRequest.serviceSubType,
				Additional_Details__c = serviceRequest.additionalDetails,
				WhatId = serviceRequest.associatedId,
				Priority = assignmentMap.priority,
				ActivityDate = Date.today().addDays(assignmentMap.slaHours / 24),
				OwnerId = ownerID,
				Policy__c = serviceRequest.associatedId
			);

			insert newTask;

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
