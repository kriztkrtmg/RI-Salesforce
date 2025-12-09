/**
 * @description Helper class for logging communication automation execution
 * @author Binod Mishra
 * @date 2025
 */
public with sharing class RI_CommAutomationLoggingHelper {
    /**
     * @description Creates log records for email sending results
     * @param emailResults List of email send results
     * @param automation The automation configuration
     * @param targetRecords Map of record ID to target record
     */
    public static void logEmailResults(
        List<Messaging.SendEmailResult> emailResults,
        Communication_Automation__c automation,
        Map<String, sObject> targetRecords
    ) {
        if (emailResults == null || emailResults.isEmpty()) {
            return;
        }

        List<RI_Log__c> logsToInsert = new List<RI_Log__c>();
        Integer index = 0;

        for (Messaging.SendEmailResult result : emailResults) {
            // Get the corresponding target record (emails are sent in order)
            sObject targetRecord = RI_CommAutomationLogUtility.getTargetRecordByIndex(index, targetRecords);

            RI_Log__c logRecord = new RI_Log__c();
            logRecord.Communication_Automation__c = automation.Id;
            logRecord.Job_Id__c = automation.Job_Id__c;
            logRecord.Action__c = 'Email Sent';
            logRecord.Record_ID__c = automation.Id;
            logRecord.SObject_Type__c = automation.Target_Object__c;

            if (result.isSuccess()) {
                logRecord.Status__c = 'Success';
                logRecord.Description__c = 'Email sent successfully for automation: ' + automation.Name;
            } else {
                logRecord.Status__c = 'Failed';
                String errorMessage = 'Email failed for automation: ' + automation.Name;
                if (!result.getErrors().isEmpty()) {
                    errorMessage += '. Errors: ' + result.getErrors()[0].getMessage();
                }
                logRecord.Description__c = errorMessage;
            }

            // Set Policy or Account lookup based on target object
            if (targetRecord != null) {
                RI_CommAutomationLogUtility.setRelatedRecordFields(
                    logRecord,
                    targetRecord,
                    automation.Target_Object__c
                );
            }

            logsToInsert.add(logRecord);
            index++;
        }

        RI_CommAutomationLogUtility.insertLogs(logsToInsert);
    }

    /**
     * @description Creates log records for task creation results
     * @param tasks List of tasks that were created
     * @param saveResults List of DML save results
     * @param automation The automation configuration
     */
    public static void logTaskResults(
        List<Task> tasks,
        List<Database.SaveResult> saveResults,
        Communication_Automation__c automation
    ) {
        if (tasks == null || tasks.isEmpty() || saveResults == null || saveResults.isEmpty()) {
            return;
        }

        List<RI_Log__c> logsToInsert = new List<RI_Log__c>();

        for (Integer i = 0; i < saveResults.size(); i++) {
            Task task = tasks[i];
            Database.SaveResult result = saveResults[i];

            RI_Log__c logRecord = new RI_Log__c();
            logRecord.Communication_Automation__c = automation.Id;
            logRecord.Action__c = 'Task Created';
            logRecord.Job_Id__c = automation.Job_Id__c;
            logRecord.Record_ID__c = automation.Id;
            logRecord.SObject_Type__c = automation.Target_Object__c;

            if (result.isSuccess()) {
                logRecord.Status__c = 'Success';
                logRecord.Description__c =
                    'Task created successfully for automation: ' +
                    automation.Name +
                    '. Subject: ' +
                    task.Subject;
            } else {
                logRecord.Status__c = 'Failed';
                String errorMessage = 'Task creation failed for automation: ' + automation.Name;
                if (!result.getErrors().isEmpty()) {
                    errorMessage += '. Errors: ' + result.getErrors()[0].getMessage();
                }
                logRecord.Description__c = errorMessage;
            }

            // Set Policy or Account lookup based on automation target object
            if (task.WhatId != null) {
                switch on automation.Target_Object__c {
                    when 'VRNA__Policy__c' {
                        logRecord.Policy__c = task.WhatId;
                    }
                    when 'Account' {
                        logRecord.Account__c = task.WhatId;
                    }
                }
            }

            logsToInsert.add(logRecord);
        }

        RI_CommAutomationLogUtility.insertLogs(logsToInsert);
    }

    /**
     * @description Creates log records for SMS sending results
     * @param smsDetailWrappers List of SMS detail wrappers
     * @param automation The automation configuration
     * @param successCount Number of successfully sent SMS
     */
    public static void logSMSResults(
        List<RI_CommAutomationSMSHelper.SMSDetailWrapper> smsDetailWrappers,
        Communication_Automation__c automation,
        Integer successCount
    ) {
        if (smsDetailWrappers == null || smsDetailWrappers.isEmpty()) {
            return;
        }

        List<RI_Log__c> logsToInsert = new List<RI_Log__c>();

        // Query target records for policy/account lookup
        Set<Id> targetRecordIds = new Set<Id>();
        for (RI_CommAutomationSMSHelper.SMSDetailWrapper wrapper : smsDetailWrappers) {
            if (wrapper.targetRecordId != null) {
                targetRecordIds.add(wrapper.targetRecordId);
            }
        }

        Map<Id, sObject> targetRecordsMap = RI_CommAutomationLogUtility.queryTargetRecords(
            targetRecordIds,
            automation.Target_Object__c
        );

        for (RI_CommAutomationSMSHelper.SMSDetailWrapper wrapper : smsDetailWrappers) {
            RI_Log__c logRecord = new RI_Log__c();
            logRecord.Communication_Automation__c = automation.Id;
            logRecord.Action__c = 'SMS Sent';
            logRecord.Job_Id__c = automation.Job_Id__c;
            logRecord.Record_ID__c = automation.Id;
            logRecord.SObject_Type__c = automation.Target_Object__c;

            // Note: We don't have individual SMS send results, so we assume success based on overall count
            // In production, you might want to enhance this to track individual SMS results
            if (successCount > 0) {
                logRecord.Status__c = 'Success';
                logRecord.Description__c = 'SMS sent successfully for automation: ' + automation.Name;
            } else {
                logRecord.Status__c = 'Failed';
                logRecord.Description__c = 'SMS sending failed for automation: ' + automation.Name;
            }

            // Set Policy or Account lookup
            if (wrapper.targetRecordId != null && targetRecordsMap.containsKey(wrapper.targetRecordId)) {
                sObject targetRecord = targetRecordsMap.get(wrapper.targetRecordId);
                RI_CommAutomationLogUtility.setRelatedRecordFields(
                    logRecord,
                    targetRecord,
                    automation.Target_Object__c
                );
            }

            logsToInsert.add(logRecord);
        }

        RI_CommAutomationLogUtility.insertLogs(logsToInsert);
    }
}
