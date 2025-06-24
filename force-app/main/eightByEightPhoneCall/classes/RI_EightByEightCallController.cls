/**
 * @description
 * Controller class that provides entry points to initiate calls
 * through the 8x8 telephony API.
 */

@SuppressWarnings('PMD.ApexCRUDViolation')
public with sharing class RI_EightByEightCallController {
    /**
     * @description
     * Initiates an outbound call to the customer based on the purpose of the call.
     *
     * @param recordId - ID of the Policy or Task record triggering the call
     * @param callPurpose - Purpose of the call
     *
     * @throws AuraHandledException - if required data is missing or callout fails
     */
    @AuraEnabled
    public static void initiatePhoneCallToCustomer(Id recordId, String callPurpose) {
        Logger.info('Initiating Phone Call To Customer for Record ID: ' + recordId);
        Logger.info('Purpose Of The Phone Call: ' + callPurpose);

        // Build the call request
        RI_CallRequestDTO callRequest = RI_CallRequestBuilder.buildCallRequest(recordId, callPurpose);

        // Make the callout to 8x8
        RI_EightByEightCallService.makeCallout(callRequest);

        Logger.saveLog();
    }

    /**
     * @description
     * Retrieves the associated record information and Type for a Task.
     *
     * @param taskId The Id of the Task to fetch information for
     * @return Map<String, Object> containing whatId, whatType, isValidForCall, and taskType
     * @throws AuraHandledException if the Task is not found or there's an error in processing
     */
    @AuraEnabled
    public static Map<String, Object> getTaskInfo(Id taskId) {
        try {
            // Initialize default result values
            Id whatId = null;
            String whatType = null;
            Boolean isValidForCall = false;
            String taskType = null;

            // Query task with a null check to avoid null pointer exceptions
            Task task = [SELECT WhatId, Type FROM Task WHERE Id = :taskId LIMIT 1];
            taskType = task.Type;
            whatId = task.WhatId;

            // Only proceed with validation if WhatId exists
            if (whatId != null) {
                // Get SObject Type from the Id prefix
                Schema.SObjectType whatObjectType = whatId.getSObjectType();

                // Handle Policy object
                if (whatObjectType == Schema.VRNA__Policy__c.SObjectType) {
                    whatType = 'VRNA__Policy__c';
                    isValidForCall = true;
                }
                // Handle Account object
                else if (whatObjectType == Schema.Account.SObjectType) {
                    whatType = 'Account';

                    // Get valid record type ids once
                    Map<String, Schema.RecordTypeInfo> recordTypesByDevName = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName();
                    Set<Id> validAccountRecordTypeIds = new Set<Id>{
                        recordTypesByDevName.get('Business_Account_Customer').getRecordTypeId(),
                        recordTypesByDevName.get('Business_Account_Suspect_Prospect').getRecordTypeId(),
                        recordTypesByDevName.get('Individual_Account_Customer').getRecordTypeId(),
                        recordTypesByDevName.get('Individual_Account_Suspect_Prospect').getRecordTypeId()
                    };

                    // Query the account record type and check if it's valid
                    String accountRecordTypeId = [SELECT RecordTypeId FROM Account WHERE Id = :whatId LIMIT 1]
                    .RecordTypeId;
                    isValidForCall = validAccountRecordTypeIds.contains(accountRecordTypeId);
                }
                // For any other object type, leave default values (null and false)
            }

            // Return the result map
            return new Map<String, Object>{
                'whatId' => whatId,
                'whatType' => whatType,
                'isValidForCall' => isValidForCall,
                'taskType' => taskType
            };
        } catch (Exception e) {
            Logger.error('Error fetching task info: ' + e.getMessage());
            Logger.saveLog();

            // Log the error and throw an AuraHandledException
            String msg = 'Error Fetching Task Information. Please contact product support';
            AuraHandledException ahe = new AuraHandledException(msg);
            ahe.setMessage(msg);
            throw ahe;
        }
    }
}
