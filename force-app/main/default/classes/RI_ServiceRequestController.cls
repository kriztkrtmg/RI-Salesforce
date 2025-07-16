/**
 * @description Controller for Service Request creation from LWC and related logic.
 * Handles owner assignment, task creation, and routing for service requests.
 * @author Veruna Engineering
 */
@SuppressWarnings('PMD.ApexCRUDViolation')
public with sharing class RI_ServiceRequestController {
    private static final String SERVICE_REQUEST_RECORD_TYPE = 'Service_Request_Task';
    private static final String SERVICE_REQUEST_ASSIGNMENT_TEMPLATE = 'SR_Assignment';
    private static final String SERVICE_REQUEST_SUBMISSION_TEMPLATE = 'SR_Submission_Producer';

    /**
     * @description Retrieves a VRNA__Policy__c record by its Id, including key owner and carrier fields.
     * @param recordId The Id of the policy record to retrieve.
     * @return The VRNA__Policy__c record, or null if not found or if recordId is null.
     */
    public static VRNA__Policy__c getRecordById(Id recordId) {
        if (recordId == null) {
            return null;
        }
        return [
            SELECT
                Id,
                Name,
                VRNA__Account_Manager__c,
                Customer_Service_Representative__c,
                Customer_Service_Representative__r.IsActive,
                VRNA__Issuing_Carrier__c
            FROM VRNA__Policy__c
            WHERE Id = :recordId
            LIMIT 1
        ];
    }

    /**
     * @description Context object to group related parameters for service request processing.
     */
    private class ServiceRequestContext {
        public RI_ServiceRequestHelper serviceRequest;
        public VRNA__Policy__c policy;
        public RI_ServiceRequestAssignmentHelper assignmentMap;
        public Id ownerId;
        // No-arg constructor (default)
    }

    /**
     * @description Creates a Service Request Task based on the provided helper.
     * @param serviceRequest The helper object containing request details.
     * @throws AuraHandledException if the user lacks permission or required data is missing.
     */
    @AuraEnabled
    public static void createServiceRequest(RI_ServiceRequestHelper serviceRequest) {
        validateTaskAccess();
        try {
            VRNA__Policy__c policy = validateAndGetPolicy(serviceRequest.policyId);
            RI_ServiceRequestAssignmentHelper assignmentMap = getAssignmentInfo(serviceRequest);
            Id ownerId = determineOwner(serviceRequest, policy, assignmentMap);
            ServiceRequestContext ctx = new ServiceRequestContext();
            ctx.serviceRequest = serviceRequest;
            ctx.policy = policy;
            ctx.assignmentMap = assignmentMap;
            ctx.ownerId = ownerId;
            Task newTask = buildTask(ctx);
            insert newTask;
        } catch (Exception ex) {
            Logger.error(ex.getMessage(), ex);
            throw new AuraHandledException('Failed to create Service Request: ' + ex.getMessage());
        }
    }

    /**
     * @description Validates that the current user has access to Task records
     * @throws AuraHandledException if access is denied
     */
    private static void validateTaskAccess() {
        if (!Schema.sObjectType.Task.isAccessible()) {
            throw new AuraHandledException('You don\'t have permission to access Task records.');
        }
    }

    /**
     * @description Validates and retrieves the policy record
     * @param policyId The ID of the policy to retrieve
     * @return The policy record
     * @throws AuraHandledException if policy is not found
     */
    private static VRNA__Policy__c validateAndGetPolicy(Id policyId) {
        VRNA__Policy__c policy = getRecordById(policyId);
        if (policy == null) {
            throw new AuraHandledException('Unable to find policy record with the given id: ' + policyId);
        }
        return policy;
    }

    /**
     * @description Gets assignment information for the service request
     * @param serviceRequest The service request helper
     * @return The assignment information
     */
    private static RI_ServiceRequestAssignmentHelper getAssignmentInfo(RI_ServiceRequestHelper serviceRequest) {
        RI_ServiceRequestAssignmentHelper.initializeAssignmentRules();
        return RI_ServiceRequestAssignmentHelper.getAssignmentInfo(
            serviceRequest.serviceRequestType,
            serviceRequest.subType
        );
    }

    /**
     * @description Determines the owner for the service request
     * @param serviceRequest The service request helper
     * @param policy The policy record
     * @param assignmentMap The assignment information
     * @return The determined owner ID
     */
    private static Id determineOwner(
        RI_ServiceRequestHelper serviceRequest,
        VRNA__Policy__c policy,
        RI_ServiceRequestAssignmentHelper assignmentMap
    ) {
        if (serviceRequest.serviceRequestType == 'Mortgagee Change') {
            return determineMortgageChangeOwner(policy);
        }
        return determineDefaultOwner(policy, assignmentMap);
    }

    /**
     * @description Determines the default owner based on assignment rules
     * @param policy The policy record
     * @param assignmentMap The assignment information
     * @return The determined owner ID
     */
    private static Id determineDefaultOwner(VRNA__Policy__c policy, RI_ServiceRequestAssignmentHelper assignmentMap) {
        if (assignmentMap.assignment.equals('AM')) {
            return policy.VRNA__Account_Manager__c;
        }
        Boolean isCsrAvailable = (policy.Customer_Service_Representative__c != null &&
        policy.Customer_Service_Representative__r.IsActive);
        return isCsrAvailable ? policy.Customer_Service_Representative__c : policy.VRNA__Account_Manager__c;
    }

    /**
     * @description Builds the task record for the service request
     * @param ctx The context object containing all required data
     * @return The constructed task record
     */
    private static Task buildTask(ServiceRequestContext ctx) {
        return new Task(
            RecordTypeId = Schema.SObjectType.Task.getRecordTypeInfosByDeveloperName()
                .get(SERVICE_REQUEST_RECORD_TYPE)
                .getRecordTypeId(),
            Type = 'Service Request - ' + ctx.serviceRequest.serviceRequestType,
            Subject = 'SR - ' +
                ctx.serviceRequest.serviceRequestType +
                (ctx.serviceRequest.subType != 'N/A' ? '/' + ctx.serviceRequest.subType : '') +
                ' : ' +
                ctx.policy.Name,
            Service_Request_Type__c = ctx.serviceRequest.serviceRequestType,
            Sub_Type__c = ctx.serviceRequest.subType,
            Description = ctx.serviceRequest.details,
            WhatId = ctx.serviceRequest.policyId,
            Priority = ctx.assignmentMap.priority,
            ActivityDate = Date.today().addDays(ctx.assignmentMap.slaHours / 24),
            OwnerId = ctx.ownerId,
            Policy__c = ctx.serviceRequest.policyId
        );
    }

    /**
     * @description Determines the appropriate owner for Mortgagee Change requests based on carrier
     * @param policy The policy record to evaluate
     * @return The determined owner ID (queue or user)
     */
    private static Id determineMortgageChangeOwner(VRNA__Policy__c policy) {
        Id queueId = getLenderDockQueueId();
        if (isCitizensCarrier(policy)) {
            return getDefaultOwner(policy);
        }
        // For non-Citizens or lookup failure, assign to queue if found
        return queueId != null ? queueId : getDefaultOwner(policy);
    }

    private static Id getLenderDockQueueId() {
        try {
            return [SELECT Id FROM Group WHERE DeveloperName = 'LenderDock_Rejection_Queue' AND Type = 'Queue' LIMIT 1]
            .Id;
        } catch (Exception e) {
            return null;
        }
    }

    /**
     * @description Determines if the given policy is issued by a Citizens carrier.
     * @param policy The VRNA__Policy__c record to check.
     * @return true if the policy's issuing carrier is a Citizens carrier, false otherwise.
     */
    public static Boolean isCitizensCarrier(VRNA__Policy__c policy) {
        if (policy.VRNA__Issuing_Carrier__c == null) {
            return false;
        }
        try {
            List<Account> carriers = [
                SELECT Name, VRNA__Issuing_Carrier__c
                FROM Account
                WHERE
                    Id = :policy.VRNA__Issuing_Carrier__c
                    AND Name = 'Citizens Property Insurance Corporation'
                    AND VRNA__Issuing_Carrier__c = TRUE
                LIMIT 1
            ];
            return !carriers.isEmpty();
        } catch (Exception e) {
            return false;
        }
    }

    private static Id getDefaultOwner(VRNA__Policy__c policy) {
        Boolean isCsrAvailable = (policy.Customer_Service_Representative__c != null &&
        policy.Customer_Service_Representative__r.IsActive);
        return isCsrAvailable ? policy.Customer_Service_Representative__c : policy.VRNA__Account_Manager__c;
    }
}
