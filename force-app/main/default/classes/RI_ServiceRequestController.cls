public with sharing class RI_ServiceRequestController {

    private static final String SERVICE_REQUEST_RECORD_TYPE = 'Service_Request_Task';

    @AuraEnabled
    public static void createServiceRequest(RI_ServiceRequestHelper serviceRequest) {

         if (!Schema.sObjectType.Task.isAccessible()) {
            throw new AuraHandledException('You don\'t have permission to access Task records.');
        }

        Task newTask = new Task(
            RecordTypeId = Schema.SObjectType.Task.getRecordTypeInfosByDeveloperName().get(SERVICE_REQUEST_RECORD_TYPE).getRecordTypeId(),
            Type = serviceRequest.serviceRequestType,
            Subject = serviceRequest.serviceRequestType + (serviceRequest.subType != 'N/A'?'-' + serviceRequest.subType:'' ) + ':' + serviceRequest.policyId,
            Service_Request_Type__c = serviceRequest.serviceRequestType,
            Sub_Type__c = serviceRequest.subType,
            Priority = serviceRequest.priority,
            Description = serviceRequest.details,
            WhatId = serviceRequest.policyId
        );
        insert newTask;
    }
}