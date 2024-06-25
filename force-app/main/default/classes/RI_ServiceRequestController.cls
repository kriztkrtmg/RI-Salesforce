public with sharing class RI_ServiceRequestController {

    private static final String SERVICE_REQUEST_RECORD_TYPE = 'Service_Request_Task';

    public static VRNA__Policy__c getRecordById(Id recordId) {
        if (recordId == null) {
            return null;
        }
        return [SELECT Id, Name, VRNA__Account_Manager__c FROM VRNA__Policy__c WHERE Id = :recordId LIMIT 1];
    }

    public static Id getQueueId(){
        Group csrGroup  = [select Id from Group where Type = 'Queue' AND DeveloperNAME = 'CSR_Queue'];
        if (csrGroup != null){
            return csrGroup.Id;
        }
        return null;
    }

    @AuraEnabled
    public static void createServiceRequest(RI_ServiceRequestHelper serviceRequest) {
         if (!Schema.sObjectType.Task.isAccessible()) {
            throw new AuraHandledException('You don\'t have permission to access Task records.');
        }
        VRNA__Policy__c policy = getRecordById(serviceRequest.policyId);
        RI_ServiceRequestAssignmentHelper.initializeAssignmentRules();
        RI_ServiceRequestAssignmentHelper assignmentMap = RI_ServiceRequestAssignmentHelper.getAssignmentInfo(serviceRequest.serviceRequestType, serviceRequest.subType);

        Task newTask = new Task(
            RecordTypeId = Schema.SObjectType.Task.getRecordTypeInfosByDeveloperName().get(SERVICE_REQUEST_RECORD_TYPE).getRecordTypeId(),
            Type = serviceRequest.serviceRequestType,
            Subject = serviceRequest.serviceRequestType + (serviceRequest.subType != 'N/A'?'-' + serviceRequest.subType:'' ) + ':' + policy.Name,
            Service_Request_Type__c = serviceRequest.serviceRequestType,
            Sub_Type__c = serviceRequest.subType,
            Description = serviceRequest.details,
            WhatId = serviceRequest.policyId,
            Priority = assignmentMap.priority,
            ActivityDate = Date.today().addDays(assignmentMap.slaHours / 24),
            OwnerId = assignmentMap.assignment.equals('AM') ?
                 (policy.VRNA__Account_Manager__c != null ? policy.VRNA__Account_Manager__c: getQueueId())
                 : getQueueId()
        );
        insert newTask;
    }

    // private void sendEmailForDocumentRequest(Map<Id, Account> policyIdVsAccount, Map<Id, Id> accountToContactMap, List<Document_Request__c> updatedDocReqRecords){ 
    //     try {
    //         Logger.info('sendEmailForDocumentRequest');
    //         List<Messaging.SingleEmailMessage> emailList = new List<Messaging.SingleEmailMessage>();
    //         EmailTemplate template = [SELECT Id, Subject, Description, HtmlValue, DeveloperName, Body FROM EmailTemplate WHERE DeveloperName = 'Request_Insurance_Documents' LIMIT 1];

    //         if (policyIdVsAccount.isEmpty() || updatedDocReqRecords.isEmpty()) {
    //             return;
    //         }
    //         for (Document_Request__c docrequest : updatedDocReqRecords) {
    //             Account recipientAccount = policyIdVsAccount.get(docrequest.Policy__c);

    //             Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
    //             email.setToAddresses(new String[]{policyIdVsAccount.get(docrequest.Policy__c).VRNA__Email__c});
    //             email.setTreatTargetObjectAsRecipient(false);
    //             email.setTargetObjectId(accountToContactMap.get(recipientAccount.Id));
    //             email.setTemplateId(template.id);
    //             email.setwhatId(docrequest.id);
    //             emailList.add(email);
    //         }
    //         if (!emailList.isEmpty()) {
    //             Messaging.sendEmail(emailList);
    //         }
        
    //         Logger.saveLog();
    //     }
    //     catch (Exception ex) {
    //         Logger.error(ex.getMessage(), ex);
    //         Logger.saveLog();
    //     }
    // }
}