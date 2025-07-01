/**
 * @description Abstract base class that provides a template method for handling service requests.
 *              Defines the standard process to validate, assign, and create service request tasks.
 *              Specific service types should extend this class and implement type-specific logic.
 */
@SuppressWarnings('PMD.EmptyStatementBlock,PMD.ApexCRUDViolation')
public without sharing abstract class RI_ServiceRequestHandler {
    /**
     * @description Template method for processing a service request.
     *              Validates the request, retrieves entity record, assigns an owner, creates a task,
     *              populates custom fields, and processes related records if required.
     *
     * @param requestDto The request DTO containing service type, associated entity ID, and details
     * @return The ID of the created Task record
     * @throws HandledException if validation fails (missing associatedId or serviceType)
     */
    public String processRequest(RI_ServiceRequestDto requestDto) {
        validateRequest(requestDto);

        RI_ServiceRequestEntityManager.SFEntityRecord entityRecord = RI_ServiceRequestEntityManager.getEntityRecord(
            requestDto.associatedId
        );

        RI_ServiceRequestAssignmentHelper.initializeAssignmentRules();
        RI_ServiceRequestAssignmentHelper assignmentInfo = RI_ServiceRequestAssignmentHelper.getAssignmentInfo(
            requestDto.serviceType,
            requestDto.serviceSubType
        );

        Id ownerId = determineOwner(requestDto, entityRecord, assignmentInfo);

        Task task = createBaseTask(requestDto, entityRecord, assignmentInfo);
        task.OwnerId = ownerId;

        populateTypeSpecificFields(task, requestDto);

        if (!Schema.SObjectType.Task.isCreateable()) {
            throw new HandledException('Insufficient permissions to create Task records.');
        }

        insert task;

        processRelatedRecords(task.Id, requestDto);
        return task.Id;
    }
    /**
     * @description Determines the appropriate owner for the service task.
     *
     * @param requestDto The service request DTO.
     * @param entityRecord The entity record to evaluate assignment from.
     * @param assignmentInfo The assignment configuration returned by the helper.
     * @return The determined owner ID.
     */
    protected virtual Id determineOwner(
        RI_ServiceRequestDto requestDto,
        RI_ServiceRequestEntityManager.SFEntityRecord entityRecord,
        RI_ServiceRequestAssignmentHelper assignmentInfo
    ) {
        if (entityRecord == null) {
            return null;
        }

        // Handle policy-specific assignment logic
        if (entityRecord.objectType == 'VRNA__Policy__c') {
            VRNA__Policy__c policy = (VRNA__Policy__c) entityRecord.record;
            return RI_PolicyOwnerResolver.resolveOwner(policy, assignmentInfo);
        }

        return null;
    }

    /**
     * @description Creates and returns a base Task record populated with common fields across all service requests.
     *
     * @param requestDto The service request DTO.
     * @param entityRecord The associated entity record with object type and name information
     * @param assignmentInfo The assignment information for SLA and priority.
     * @return A Task record ready to be inserted.
     */
    protected Task createBaseTask(
        RI_ServiceRequestDto requestDto,
        RI_ServiceRequestEntityManager.SFEntityRecord entityRecord,
        RI_ServiceRequestAssignmentHelper assignmentInfo
    ) {
        Task newTask = new Task();

        newTask.RecordTypeId = Schema.SObjectType.Task.getRecordTypeInfosByDeveloperName()
            .get('Service_Request_Task')
            .getRecordTypeId();
        newTask.Type = 'Service Request - ' + requestDto.serviceType;

        newTask.Subject = getTaskName(requestDto, entityRecord);

        newTask.Service_Request_Type__c = requestDto.serviceType;
        newTask.Additional_Details__c = requestDto.additionalDetails;
        newTask.WhatId = requestDto.associatedId;
        newTask.Priority = assignmentInfo.priority;

        // Only assign Policy__c if the associated ID is a VRNA__Policy__c record
        if (entityRecord != null && entityRecord.objectType == 'VRNA__Policy__c') {
            newTask.Policy__c = requestDto.associatedId;
        }

        if (requestDto.serviceSubType != null && requestDto.serviceSubType != 'N/A') {
            newTask.Sub_Type__c = requestDto.serviceSubType;
        }
        // Handle Quote Accepted assignment
        quoteAcceptedAssignment(requestDto, newTask);

        // Handle Beat the Premium assignment
        if (requestDto.serviceType == 'Beat the Premium' && requestDto.preferredContactDate != null) {
            newTask.ActivityDate = requestDto.preferredContactDate.addDays(-45);
        } else if (assignmentInfo.slaHours != null) {
            newTask.ActivityDate = Date.today().addDays(assignmentInfo.slaHours / 24);
        }

        if (requestDto.preferredContactDate != null) {
            newTask.Preferred_Contact_Date__c = requestDto.preferredContactDate;
        }

        return newTask;
    }

    /**
     * @description Validates the request DTO.
     *
     * @param requestDto The service request DTO.
     */
    protected virtual void validateRequest(RI_ServiceRequestDto requestDto) {
        RI_ServiceRequestValidation.validateRequest(requestDto);
    }

    /**
     * @description Assigns the proposed carrier and additional details to the task when the service type is Quote Accepted.
     *
     * @param requestDto The service request DTO.
     * @param newTask The task being created.
     */
    private void quoteAcceptedAssignment(RI_ServiceRequestDto requestDto, Task newTask) {
        if (requestDto.serviceType == 'Quote Accepted' && requestDto.secondaryAssociatedId != null) {
            newTask.Proposed_Carrier__c = requestDto.secondaryAssociatedId;
            Proposed_Carrier__c proposedCarrier = [
                SELECT Id, Carrier_Name__r.Name, Comments__c
                FROM Proposed_Carrier__c
                WHERE Id = :requestDto.secondaryAssociatedId
                LIMIT 1
            ];
            if (proposedCarrier == null) {
                return;
            }
            // Set additional details with carrier name and comments
            String additionalDetails = 'Quote Accepted - ' + proposedCarrier.Carrier_Name__r.Name;
            if (proposedCarrier.Comments__c != null) {
                additionalDetails += '\n\nAdditional comments: ' + proposedCarrier.Comments__c;
            }
            // Set additional details with carrier name
            newTask.Additional_Details__c = additionalDetails;
        }
    }

    /**
     * @description Returns the task name.
     *
     * @param requestDto The service request DTO.
     * @param entityRecord The associated entity record with object type and name information
     * @return The task name.
     */
    protected String getTaskName(
        RI_ServiceRequestDto requestDto,
        RI_ServiceRequestEntityManager.SFEntityRecord entityRecord
    ) {
        String subjectSuffix = entityRecord != null ? ' : ' + entityRecord.recordName : '';

        return 'SR - ' +
            requestDto.serviceType +
            (requestDto.serviceSubType != null &&
                requestDto.serviceSubType != 'N/A'
                ? '/' + requestDto.serviceSubType
                : '') +
            subjectSuffix;
    }

    /**
     * @description Optional method to be implemented by each concrete handler to populate
     *              task fields specific to the service type. Default does nothing.
     *
     * @param task The task being created.
     * @param requestDto The original service request DTO.
     */
    protected virtual void populateTypeSpecificFields(Task task, RI_ServiceRequestDto requestDto) {
        // Default implementation does nothing - specific handlers override as needed
    }

    /**
     * @description Optional method to process any related records, like drivers or vehicles,
     *              associated with the task. Default does nothing.
     *
     * @param taskId The ID of the task that was created.
     * @param requestDto The original service request DTO.
     */
    protected virtual void processRelatedRecords(Id taskId, RI_ServiceRequestDto requestDto) {
        // Default implementation does nothing - specific handlers override as needed
    }
}
