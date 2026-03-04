/**
 * @description
 * Builder class that constructs call request objects with all necessary data.
 */
@SuppressWarnings('PMD.ApexCRUDViolation')
public with sharing class RI_CallRequestBuilder {
    /**
     * @description
     * Builds a call request DTO with all necessary information.
     *
     * @param recordId - ID of the Policy, Account, or Task record
     * @param callSource - Source/purpose of the call
     * @return RI_CallRequestDTO - Populated call request object
     *
     * @throws AuraHandledException - if required data is missing
     */
    public static RI_CallRequestDTO buildCallRequest(Id recordId, String callSource) {
        RI_CallRequestDTO request = new RI_CallRequestDTO();

        // Set agent ID for current user
        setAgentId(request);

        // Set the call source
        request.callSource = callSource;

        // Process the record based on its type
        Schema.SObjectType objectType = recordId.getSObjectType();

        if (objectType == Schema.Task.SObjectType) {
            processTaskRecord(recordId, request);
        } else if (objectType == Schema.VRNA__Policy__c.SObjectType) {
            processPolicyRecord(recordId, request);
        } else if (objectType == Schema.Account.SObjectType) {
            processAccountRecord(recordId, request);
        } else if (objectType == Schema.Partner__c.SObjectType) {
            processPartnerRecord(recordId, request);
        } else {
            throwException('Call Functionality is only available for Accounts, Policies, Tasks and Partners.');
        }

        return request;
    }

    /**
     * @description
     * Sets the agent ID for the current user in the request
     *
     * @param request - The call request object to update
     * @throws AuraHandledException - if agent ID is not found
     */
    private static void setAgentId(RI_CallRequestDTO request) {
        User currentUser = [SELECT Eightx8_Agent_ID__c FROM User WHERE Id = :UserInfo.getUserId() LIMIT 1];
        if (String.isBlank(currentUser.Eightx8_Agent_ID__c)) {
            throwException('Agent ID not found. Please contact Product Support Team.');
        }
        request.agentId = currentUser.Eightx8_Agent_ID__c;
    }

    /**
     * @description
     * Processes a Task record for call initiation
     *
     * @param taskId - ID of the Task record
     * @param request - The call request object to update
     * @throws AuraHandledException - if processing fails
     */
    private static void processTaskRecord(Id taskId, RI_CallRequestDTO request) {
        request.taskId = taskId;

        // Retrieve WhatId from Task
        Task taskRecord = [SELECT WhatId FROM Task WHERE Id = :taskId LIMIT 1];

        if (taskRecord.WhatId == null) {
            throwException('Call initiation failed: the selected task is not related to a record.');
        }

        Schema.SObjectType whatType = taskRecord.WhatId.getSObjectType();

        if (whatType == Schema.VRNA__Policy__c.SObjectType) {
            processPolicyRecord(taskRecord.WhatId, request);
        } else if (whatType == Schema.Account.SObjectType) {
            processAccountRecord(taskRecord.WhatId, request);
        } else {
            throwException('Call initiation failed: the selected task is not related to a policy or account.');
        }
    }

    /**
     * @description
     * Processes a Policy record for call initiation
     *
     * @param policyId - ID of the Policy record
     * @param request - The call request object to update
     * @throws AuraHandledException - if processing fails
     */
    private static void processPolicyRecord(Id policyId, RI_CallRequestDTO request) {
        request.policyId = policyId;

        // Query policy with account details
        VRNA__Policy__c policy = [
            SELECT
                Id,
                VRNA__Account__c,
                VRNA__Account__r.Name,
                VRNA__Account__r.Normalized_Phone_Number__c,
                Related_Branch__r.Phone__c,
                Related_Branch__r.OB_Queue_Id__c
            FROM VRNA__Policy__c
            WHERE Id = :policyId
            LIMIT 1
        ];

        request.accountId = policy.VRNA__Account__c;
        request.accountName = policy.VRNA__Account__r.Name;

        // Validate phone number
        if (String.isBlank(policy.VRNA__Account__r.Normalized_Phone_Number__c)) {
            throwException('Phone number not found for the account. Call cannot be initiated.');
        }
        request.contactNumber = policy.VRNA__Account__r.Normalized_Phone_Number__c;

        // Set phone and queue ID based on branch
        if (
            policy.Related_Branch__r != null &&
            String.isNotBlank(policy.Related_Branch__r.OB_Queue_Id__c) &&
            String.isNotBlank(policy.Related_Branch__r.Phone__c)
        ) {
            request.callerId = '1' + policy.Related_Branch__r.Phone__c;
            request.queueId = policy.Related_Branch__r.OB_Queue_Id__c;
        } else {
            throwException('Outbound calling is not set up for your agency. Please contact Product Support Team.');
        }
    }

    /**
     * @description
     * Processes an Account record for call initiation
     *
     * @param accountId - ID of the Account record
     * @param request - The call request object to update
     * @throws AuraHandledException - if processing fails
     */
    private static void processAccountRecord(Id accountId, RI_CallRequestDTO request) {
        request.accountId = accountId;

        // Get valid record type ids once
        Map<String, Schema.RecordTypeInfo> recordTypesByDevName = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName();
        Set<Id> validAccountRecordTypeIds = new Set<Id>{
            recordTypesByDevName.get('Business_Account_Customer').getRecordTypeId(),
            recordTypesByDevName.get('Business_Account_Suspect_Prospect').getRecordTypeId(),
            recordTypesByDevName.get('Individual_Account_Customer').getRecordTypeId(),
            recordTypesByDevName.get('Individual_Account_Suspect_Prospect').getRecordTypeId()
        };

        // Query account details
        Account account = [
            SELECT
                Id,
                RecordTypeId,
                Name,
                Normalized_Phone_Number__c,
                Related_Branch__r.Phone__c,
                Related_Branch__r.OB_Queue_Id__c
            FROM Account
            WHERE Id = :accountId
            LIMIT 1
        ];

        if (!validAccountRecordTypeIds.contains(account.RecordTypeId)) {
            throwException('Call Insured functionality is not available for this account type.');
        }

        request.accountName = account.Name;

        // Validate phone number
        if (String.isBlank(account.Normalized_Phone_Number__c)) {
            throwException('Phone number not found for the account. Call cannot be initiated.');
        }
        request.contactNumber = account.Normalized_Phone_Number__c;

        // Set phone and queue ID based on branch
        if (
            account.Related_Branch__r != null &&
            String.isNotBlank(account.Related_Branch__r.Phone__c) &&
            String.isNotBlank(account.Related_Branch__r.OB_Queue_Id__c)
        ) {
            request.callerId = '1' + account.Related_Branch__r.Phone__c;
            request.queueId = account.Related_Branch__r.OB_Queue_Id__c;
        } else {
            throwException('Outbound calling is not set up for your agency. Please contact Product Support Team.');
        }
    }

    /**
     * @description
     * Processes a Partner record for call initiation
     *
     * @param partnerId - ID of the Partner record
     * @param request - The call request object to update
     * @throws AuraHandledException - if processing fails
     */
    private static void processPartnerRecord(Id partnerId, RI_CallRequestDTO request) {
        request.partnerId = partnerId;

        Partner__c partner = [
            SELECT Id, Name, Phone__c
            FROM Partner__c
            WHERE Id = :partnerId
            LIMIT 1
        ];

        request.accountName = partner.Name;

        if (String.isBlank(partner.Phone__c)) {
            throwException('Phone number not found for the partner. Call cannot be initiated.');
        }
        request.contactNumber = partner.Phone__c;

        // Get current user's branch and resolve Agency_Meta__c for callerId/queueId
        User currentUser = [SELECT VRNA__Branch__c FROM User WHERE Id = :UserInfo.getUserId() LIMIT 1];
        if (String.isBlank(currentUser.VRNA__Branch__c)) {
            throwException('Branch not configured for your user. Please contact Product Support Team.');
        }

        List<Agency_Meta__c> agencyMetas = [
            SELECT Phone__c, OB_Queue_Id__c
            FROM Agency_Meta__c
            WHERE Agency_Name__c = :currentUser.VRNA__Branch__c
            LIMIT 1
        ];

        if (
            agencyMetas.isEmpty() ||
            String.isBlank(agencyMetas[0].Phone__c) ||
            String.isBlank(agencyMetas[0].OB_Queue_Id__c)
        ) {
            throwException('Outbound calling is not set up for your agency. Please contact Product Support Team.');
        }

        request.callerId = '1' + agencyMetas[0].Phone__c;
        request.queueId = agencyMetas[0].OB_Queue_Id__c;
    }

    /**
     * @description
     * Helper method to throw consistent exceptions
     *
     * @param message - The error message
     * @throws AuraHandledException - with the provided message
     */
    private static void throwException(String message) {
        AuraHandledException e = new AuraHandledException(message);
        e.setMessage(message);
        throw e;
    }
}
