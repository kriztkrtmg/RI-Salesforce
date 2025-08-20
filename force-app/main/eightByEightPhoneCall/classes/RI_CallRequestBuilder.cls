/**
 * @description
 * Builder class that constructs call request objects with all necessary data.
 */
@SuppressWarnings('PMD.ApexCRUDViolation')
public with sharing class RI_CallRequestBuilder {
    /**
     * @description
     * Map of branch names to their corresponding 8x8 queue IDs.
     */
    private static final Map<String, String> BRANCH_TO_QUEUE_MAP = new Map<String, String>{
        'Active Auto Insurance' => '236',
        'All-Star Insurance' => '236',
        'Charleston' => '111',
        'Durbin Creek Insurance' => '111',
        'First Avenue Insurance' => '238',
        'Florida United Insurance' => '238',
        'Gary L Harrington Insurance' => '239',
        'Golden Insurance' => '238',
        'HIG Insurance' => '237',
        'Insurance Holding Co.' => '250',
        'Janus Insurance Group' => '111',
        'JSI & Associates, LLC' => '241',
        'Leon Insurance' => '238',
        'Mckenzie Insurance Services LLC' => '243',
        'Peacock Insurance Agency' => '243',
        'Platform' => '111',
        'Savannah' => '243',
        'Bellwether Risk Management, LLC' => '111'
    };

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
        } else {
            throwException('Call Functionality is only available for Accounts, Policies and Tasks.');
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
                Agency_Phones__c,
                VRNA__Branch__c,
                VRNA__Account__r.Name,
                VRNA__Account__r.Normalized_Phone_Number__c
            FROM VRNA__Policy__c
            WHERE Id = :policyId
            LIMIT 1
        ];

        request.accountId = policy.VRNA__Account__c;
        request.callerId = '1' + policy.Agency_Phones__c;
        request.accountName = policy.VRNA__Account__r.Name;

        // Validate phone number
        if (String.isBlank(policy.VRNA__Account__r.Normalized_Phone_Number__c)) {
            throwException('Phone number not found for the account. Call cannot be initiated.');
        }
        request.contactNumber = policy.VRNA__Account__r.Normalized_Phone_Number__c;

        // Set queue ID based on branch
        setQueueId(policy.VRNA__Branch__c, request);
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
            SELECT Id, RecordTypeId, Branch_Phones__c, Branch__c, Name, Normalized_Phone_Number__c
            FROM Account
            WHERE Id = :accountId
            LIMIT 1
        ];

        if (!validAccountRecordTypeIds.contains(account.RecordTypeId)) {
            throwException('Call Insured functionality is not available for this account type.');
        }

        request.callerId = '1' + account.Branch_Phones__c;
        request.accountName = account.Name;

        // Validate phone number
        if (String.isBlank(account.Normalized_Phone_Number__c)) {
            throwException('Phone number not found for the account. Call cannot be initiated.');
        }
        request.contactNumber = account.Normalized_Phone_Number__c;

        // Set queue ID based on branch
        setQueueId(account.Branch__c, request);
    }

    /**
     * @description
     * Sets the queue ID based on the branch name
     *
     * @param branch - The branch name
     * @param request - The call request object to update
     * @throws AuraHandledException - if branch is not on 8x8 platform
     */
    private static void setQueueId(String branch, RI_CallRequestDTO request) {
        String queueId = BRANCH_TO_QUEUE_MAP.get(branch);
        if (String.isBlank(queueId)) {
            throwException('This functionality is only available for users on the 8x8 platform.');
        }
        request.queueId = queueId;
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
