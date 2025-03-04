@SuppressWarnings('PMD.ApexCRUDViolation')
public with sharing class RI_ServiceRequestController {

    private static final String SERVICE_REQUEST_RECORD_TYPE = 'Service_Request_Task';
    private static final String SERVICE_REQUEST_ASSIGNMENT_TEMPLATE = 'SR_Assignment';
    private static final String SERVICE_REQUEST_SUBMISSION_TEMPLATE = 'SR_Submission_Producer';

    public static VRNA__Policy__c getRecordById(Id recordId) {
        if (recordId == null) {
            return null;
        }
        return [SELECT Id, Name, VRNA__Account_Manager__c, Customer_Service_Representative__c, Customer_Service_Representative__r.IsActive FROM VRNA__Policy__c WHERE Id = :recordId LIMIT 1];
    }


    @AuraEnabled
    public static void createServiceRequest(RI_ServiceRequestHelper serviceRequest) {
        if (!Schema.sObjectType.Task.isAccessible()) {
            throw new AuraHandledException('You don\'t have permission to access Task records.');
        }
        try
        {
            VRNA__Policy__c policy = getRecordById(serviceRequest.policyId);
            if (policy == null) {
                throw new AuraHandledException('Unable to find policy record with the given id: ' + serviceRequest.policyId);
            }

            RI_ServiceRequestAssignmentHelper.initializeAssignmentRules();
            RI_ServiceRequestAssignmentHelper assignmentMap = RI_ServiceRequestAssignmentHelper.getAssignmentInfo(serviceRequest.serviceRequestType, serviceRequest.subType);


            // Determine Owner ID based on assignment rules
            ID ownerID;

            if (assignmentMap.assignment.equals('AM')) {
                ownerID = policy.VRNA__Account_Manager__c;
            } else {
                Boolean isCsrAvailable = (policy.Customer_Service_Representative__c != null && policy.Customer_Service_Representative__r.IsActive);

                ownerID = isCsrAvailable ? policy.Customer_Service_Representative__c : policy.VRNA__Account_Manager__c;
            }

            Task newTask = new Task(
                RecordTypeId = Schema.SObjectType.Task.getRecordTypeInfosByDeveloperName().get(SERVICE_REQUEST_RECORD_TYPE).getRecordTypeId(),
                Type = 'Service Request - ' + serviceRequest.serviceRequestType,
                Subject = 'SR - ' + serviceRequest.serviceRequestType + (serviceRequest.subType != 'N/A'?'/' + serviceRequest.subType:'' ) + ' : ' + policy.Name,
                Service_Request_Type__c = serviceRequest.serviceRequestType,
                Sub_Type__c = serviceRequest.subType,
                Description = serviceRequest.details,
                WhatId = serviceRequest.policyId,
                Priority = assignmentMap.priority,
                ActivityDate = Date.today().addDays(assignmentMap.slaHours / 24),
                OwnerId = ownerID,
                Policy__c = serviceRequest.policyId
            );
            insert newTask;

            //TODO disabling emails via Apex
            // Task insertedTask = [SELECT CreatedById FROM Task WHERE Id = :newTask.Id];
            // String createdById = insertedTask.CreatedById;

            // //Send to assignee
            // System.debug('@@newTask.Id: '+ newTask.Id + '\n@@SERVICE_REQUEST_ASSIGNMENT_TEMPLATE: '+ SERVICE_REQUEST_ASSIGNMENT_TEMPLATE+ '\n@@ownerID :'+ ownerID);
            // RI_EmailHandler.sendEmailNotification(newTask.Id,SERVICE_REQUEST_ASSIGNMENT_TEMPLATE,ownerID);
            // //Send to submitter
            // System.debug('@@newTask.Id: '+ newTask.Id + '\n@@SERVICE_REQUEST_ASSIGNMENT_TEMPLATE: '+ SERVICE_REQUEST_ASSIGNMENT_TEMPLATE+ '\n@@ownerID :'+ newtask.CreatedById);
            // RI_EmailHandler.sendEmailNotification(newTask.Id,SERVICE_REQUEST_SUBMISSION_TEMPLATE,newtask.CreatedById);
            

        } catch (Exception ex) {
            Logger.error(ex.getMessage(), ex);
            throw new AuraHandledException('Failed to create Service Request: ' + ex.getMessage());
        } 
    }
}