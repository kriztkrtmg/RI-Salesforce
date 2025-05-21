/**
 * @description Abstract base class that provides a template method for handling service requests.
 *              Defines the standard process to validate, assign, and create service request tasks.
 *              Specific service types should extend this class and implement type-specific logic.
 */
@SuppressWarnings('PMD.EmptyStatementBlock')
public without sharing abstract class RI_ServiceRequestHandler {
	/**
	 * Template method for processing a service request.
	 * Validates the request, retrieves policy, assigns an owner, creates a task,
	 * populates custom fields, and processes related records if required.
	 *
	 * @param requestDto The request DTO containing service type, associated policy ID, and details.
	 * @return The ID of the created Task record.
	 */
	public String processRequest(RI_ServiceRequestDto requestDto) {
		validateRequest(requestDto);

		VRNA__Policy__c policy = getPolicyRecord(requestDto.associatedId);
@SuppressWarnings('PMD.EmptyStatementBlock')
public without sharing abstract class RI_ServiceRequestHandler {
	/**
	 * Template method for processing a service request.
	 * Validates the request, retrieves policy, assigns an owner, creates a task,
	 * populates custom fields, and processes related records if required.
	 *
	 * @param requestDto The request DTO containing service type, associated policy ID, and details.
	 * @return The ID of the created Task record.
	 */
	public String processRequest(RI_ServiceRequestDto requestDto) {
		validateRequest(requestDto);

		VRNA__Policy__c policy = getPolicyRecord(requestDto.associatedId);

		RI_ServiceRequestAssignmentHelper.initializeAssignmentRules();
		RI_ServiceRequestAssignmentHelper assignmentInfo = RI_ServiceRequestAssignmentHelper.getAssignmentInfo(
			requestDto.serviceType,
			requestDto.serviceSubType
		);

		Id ownerId = determineOwner(policy, assignmentInfo);
		Task task = createBaseTask(requestDto, policy, assignmentInfo, ownerId);

		populateTypeSpecificFields(task, requestDto);
		insert task;
		RI_ServiceRequestAssignmentHelper.initializeAssignmentRules();
		RI_ServiceRequestAssignmentHelper assignmentInfo = RI_ServiceRequestAssignmentHelper.getAssignmentInfo(
			requestDto.serviceType,
			requestDto.serviceSubType
		);

		Id ownerId = determineOwner(policy, assignmentInfo);
		Task task = createBaseTask(requestDto, policy, assignmentInfo, ownerId);

		populateTypeSpecificFields(task, requestDto);
		insert task;

		processRelatedRecords(task.Id, requestDto);
		return task.Id;
	}

	/**
	 * Validates required fields in the request DTO.
	 *
	 * @param requestDto The DTO to validate.
	 * @throws HandledException if associatedId or serviceType is missing.
	 */
	protected virtual void validateRequest(RI_ServiceRequestDto requestDto) {
		if (String.isBlank(requestDto.associatedId)) {
			throw new HandledException('Associated ID is required');
		}

		if (String.isBlank(requestDto.serviceType)) {
			throw new HandledException('Service Type is required');
		}
	}
		processRelatedRecords(task.Id, requestDto);
		return task.Id;
	}

	/**
	 * Validates required fields in the request DTO.
	 *
	 * @param requestDto The DTO to validate.
	 * @throws HandledException if associatedId or serviceType is missing.
	 */
	protected virtual void validateRequest(RI_ServiceRequestDto requestDto) {
		if (String.isBlank(requestDto.associatedId)) {
			throw new HandledException('Associated ID is required');
		}

		if (String.isBlank(requestDto.serviceType)) {
			throw new HandledException('Service Type is required');
		}
	}

	/**
	 * Retrieves the policy record by ID, including necessary user reference fields.
	 *
	 * @param policyId The ID of the policy to fetch.
	 * @return The corresponding VRNA__Policy__c record.
	 */
	protected VRNA__Policy__c getPolicyRecord(Id policyId) {
		if (policyId == null) {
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
			WHERE Id = :policyId
			LIMIT 1
		];
	}

	/**
	 * Determines the appropriate owner (CSR, AM, Producer, or Queue) for the service task
	 * based on availability and assignment rules.
	 *
	 * @param policy The policy to evaluate assignment from.
	 * @param assignmentInfo The assignment configuration returned by the helper.
	 * @return The determined owner ID.
	 */
	@SuppressWarnings('PMD.CognitiveComplexity')
	protected Id determineOwner(VRNA__Policy__c policy, RI_ServiceRequestAssignmentHelper assignmentInfo) {
		ID csrQueueId = [SELECT Id FROM Group WHERE DeveloperName = 'CSR_Queue' AND Type = 'Queue' LIMIT 1].Id;
	/**
	 * Retrieves the policy record by ID, including necessary user reference fields.
	 *
	 * @param policyId The ID of the policy to fetch.
	 * @return The corresponding VRNA__Policy__c record.
	 */
	protected VRNA__Policy__c getPolicyRecord(Id policyId) {
		if (policyId == null) {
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
			WHERE Id = :policyId
			LIMIT 1
		];
	}

	/**
	 * Determines the appropriate owner (CSR, AM, Producer, or Queue) for the service task
	 * based on availability and assignment rules.
	 *
	 * @param policy The policy to evaluate assignment from.
	 * @param assignmentInfo The assignment configuration returned by the helper.
	 * @return The determined owner ID.
	 */
	@SuppressWarnings('PMD.CognitiveComplexity')
	protected Id determineOwner(VRNA__Policy__c policy, RI_ServiceRequestAssignmentHelper assignmentInfo) {
		ID csrQueueId = [SELECT Id FROM Group WHERE DeveloperName = 'CSR_Queue' AND Type = 'Queue' LIMIT 1].Id;

		Boolean isCsrAvailable =
			policy.Customer_Service_Representative__c != null && policy.Customer_Service_Representative__r.IsActive;
		Boolean isAmAvailable = policy.VRNA__Account_Manager__c != null && policy.VRNA__Account_Manager__r.IsActive;
		Boolean isProducerAvailable =
			policy.VRNA__Primary_Producer__c != null && policy.VRNA__Primary_Producer__r.IsActive;
		Boolean isCsrAvailable =
			policy.Customer_Service_Representative__c != null && policy.Customer_Service_Representative__r.IsActive;
		Boolean isAmAvailable = policy.VRNA__Account_Manager__c != null && policy.VRNA__Account_Manager__r.IsActive;
		Boolean isProducerAvailable =
			policy.VRNA__Primary_Producer__c != null && policy.VRNA__Primary_Producer__r.IsActive;

		ID ownerId;
		ID ownerId;

		switch on assignmentInfo.assignment {
			when 'CSR' {
				ownerId = isCsrAvailable
					? policy.Customer_Service_Representative__c
					: isAmAvailable ? policy.VRNA__Account_Manager__c : csrQueueId;
			}
			when 'AM' {
				ownerId = isAmAvailable
					? policy.VRNA__Account_Manager__c
					: isCsrAvailable ? policy.Customer_Service_Representative__c : csrQueueId;
			}
			when 'Producer' {
				ownerId = isProducerAvailable ? policy.VRNA__Primary_Producer__c : csrQueueId;
			}
			when else {
				ownerId = csrQueueId;
			}
		}
		return ownerId;
	}
		switch on assignmentInfo.assignment {
			when 'CSR' {
				ownerId = isCsrAvailable
					? policy.Customer_Service_Representative__c
					: isAmAvailable ? policy.VRNA__Account_Manager__c : csrQueueId;
			}
			when 'AM' {
				ownerId = isAmAvailable
					? policy.VRNA__Account_Manager__c
					: isCsrAvailable ? policy.Customer_Service_Representative__c : csrQueueId;
			}
			when 'Producer' {
				ownerId = isProducerAvailable ? policy.VRNA__Primary_Producer__c : csrQueueId;
			}
			when else {
				ownerId = csrQueueId;
			}
		}
		return ownerId;
	}

	/**
	 * Creates and returns a base Task record populated with common fields across all service requests.
	 *
	 * @param requestDto The service request DTO.
	 * @param policy The associated policy.
	 * @param assignmentInfo The assignment information for SLA and priority.
	 * @param ownerId The determined owner for the task.
	 * @return A Task record ready to be inserted.
	 */
	@SuppressWarnings('PMD.ExcessiveParameterList')
	protected Task createBaseTask(
		RI_ServiceRequestDto requestDto,
		VRNA__Policy__c policy,
		RI_ServiceRequestAssignmentHelper assignmentInfo,
		Id ownerId
	) {
		Task newTask = new Task();

		newTask.RecordTypeId = Schema.SObjectType.Task.getRecordTypeInfosByDeveloperName()
			.get('Service_Request_Task')
			.getRecordTypeId();
		newTask.Type = 'Service Request - ' + requestDto.serviceType;
		newTask.Subject =
			'SR - ' +
			requestDto.serviceType +
			(requestDto.serviceSubType != null &&
				requestDto.serviceSubType != 'N/A'
				? '/' + requestDto.serviceSubType
				: '') +
			' : ' +
			policy.Name;
		newTask.Service_Request_Type__c = requestDto.serviceType;
		newTask.Sub_Type__c = requestDto.serviceSubType;
		newTask.Additional_Details__c = requestDto.additionalDetails;
		newTask.WhatId = requestDto.associatedId;
		newTask.Policy__c = requestDto.associatedId;
		newTask.Priority = assignmentInfo.priority;
		if (
			requestDto.serviceType != null &&
			requestDto.serviceType.equals('Beat the Premium') &&
			requestDto.preferredContactDate != null
		) {
			newTask.ActivityDate = requestDto.preferredContactDate.addDays(-45);
		} else {
			newTask.ActivityDate = Date.today().addDays(assignmentInfo.slaHours / 24);
		}
		newTask.OwnerId = ownerId;

		if (requestDto.preferredContactDate != null) {
			newTask.Preferred_Contact_Date__c = requestDto.preferredContactDate;
		}
		if (requestDto.preferredContactDate != null) {
			newTask.Preferred_Contact_Date__c = requestDto.preferredContactDate;
		}

		return newTask;
	}
		return newTask;
	}

	/**
	 * Optional method to be implemented by each concrete handler to populate
	 * task fields specific to the service type. Default does nothing.
	 *
	 * @param task The task being created.
	 * @param requestDto The original service request DTO.
	 */
	protected virtual void populateTypeSpecificFields(Task task, RI_ServiceRequestDto requestDto) {
		// Default implementation does nothing - specific handlers override as needed
	}
	/**
	 * Optional method to be implemented by each concrete handler to populate
	 * task fields specific to the service type. Default does nothing.
	 *
	 * @param task The task being created.
	 * @param requestDto The original service request DTO.
	 */
	protected virtual void populateTypeSpecificFields(Task task, RI_ServiceRequestDto requestDto) {
		// Default implementation does nothing - specific handlers override as needed
	}

	/**
	 * Optional method to process any related records, like drivers or vehicles,
	 * associated with the task. Default does nothing.
	 *
	 * @param taskId The ID of the task that was created.
	 * @param requestDto The original service request DTO.
	 */
	protected virtual void processRelatedRecords(Id taskId, RI_ServiceRequestDto requestDto) {
		// Default implementation does nothing - specific handlers override as needed
	}
	/**
	 * Optional method to process any related records, like drivers or vehicles,
	 * associated with the task. Default does nothing.
	 *
	 * @param taskId The ID of the task that was created.
	 * @param requestDto The original service request DTO.
	 */
	protected virtual void processRelatedRecords(Id taskId, RI_ServiceRequestDto requestDto) {
		// Default implementation does nothing - specific handlers override as needed
	}
}

