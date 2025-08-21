/**
 * @description Helper class for Communication Automation data processing and record counting
 * @author AI Assistant
 */
@SuppressWarnings('PMD.ApexCRUDViolation')
public with sharing class RI_CommunicationAutomationDataHelper {
    /**
     * @description Updates related automation records
     * @param automationId The automation ID
     * @param automationData The automation data
     */
    public static void updateRelatedAutomations(
        String automationId,
        RI_CommAutomationWrapperHelper.AutomationData automationData
    ) {
        try {
            if (
                !Schema.sObjectType.Communication_Automation__c.isAccessible() ||
                !Schema.sObjectType.Communication_Automation__c.isUpdateable() ||
                !Schema.sObjectType.Email_Automation__c.isAccessible() ||
                !Schema.sObjectType.Email_Automation__c.isUpdateable() ||
                !Schema.sObjectType.SMS_Automation__c.isAccessible() ||
                !Schema.sObjectType.SMS_Automation__c.isUpdateable() ||
                !Schema.sObjectType.Task_Automation__c.isAccessible() ||
                !Schema.sObjectType.Task_Automation__c.isUpdateable() ||
                !Schema.sObjectType.Skipped_Automation__c.isAccessible()
            ) {
                return;
            }
            // Delete existing related records
            delete [SELECT Id FROM Email_Automation__c WHERE Communication_Automation__c = :automationId];
            delete [SELECT Id FROM SMS_Automation__c WHERE Communication_Automation__c = :automationId];
            delete [SELECT Id FROM Task_Automation__c WHERE Communication_Automation__c = :automationId];

            // Create new related records
            List<SObject> relatedRecords = new List<SObject>();

            // Email automation
            if (automationData.enableEmail && String.isNotBlank(automationData.emailTemplateId)) {
                Email_Automation__c emailAuto = new Email_Automation__c(
                    Communication_Automation__c = automationId,
                    Email_Template__c = automationData.emailTemplateId,
                    Sender_Type__c = automationData.emailSenderType,
                    Recipient_Type__c = automationData.emailRecipientType,
                    Contact_Field__c = automationData.emailContactField
                );
                relatedRecords.add(emailAuto);
            }

            // SMS automation
            if (
                automationData.enableSMS &&
                (String.isNotBlank(automationData.smsTemplate) || String.isNotBlank(automationData.smsCustomMessage))
            ) {
                SMS_Automation__c smsAuto = new SMS_Automation__c(
                    Communication_Automation__c = automationId,
                    SMS_Template__c = automationData.smsTemplate,
                    Recipient_Type__c = automationData.smsRecipientType,
                    Phone_Field__c = automationData.smsPhoneField,
                    Custom_Message__c = automationData.smsCustomMessage
                );
                relatedRecords.add(smsAuto);
            }

            // Task automation
            if (automationData.enableTask && String.isNotBlank(automationData.taskSubject)) {
                Task_Automation__c taskAuto = new Task_Automation__c(
                    Communication_Automation__c = automationId,
                    Task_Subject__c = automationData.taskSubject,
                    Task_Description__c = automationData.taskDescription,
                    Task_Type__c = automationData.taskType,
                    Task_Priority__c = automationData.taskPriority,
                    Assignee_Type__c = automationData.taskAssigneeType,
                    Assignee_Field__c = automationData.taskAssigneeField
                );
                relatedRecords.add(taskAuto);
            }

            // Insert related records
            if (!relatedRecords.isEmpty()) {
                insert relatedRecords;
            }
        } catch (Exception e) {
            System.debug('Error updating related automations: ' + e.getMessage());
            throw new AuraHandledException('Error updating related automations: ' + e.getMessage());
        }
    }

    /**
     * @description Gets the record count for an automation
     * @param automation The automation record
     * @return Integer The record count
     */
    public static Integer getRecordCountForAutomation(Communication_Automation__c automation) {
        try {
            System.debug('=== getRecordCountForAutomation called for: ' + automation.Name + ' ===');

            String targetObject = automation.Target_Object__c;
            String whereClause = automation.Where_Clause__c;

            System.debug('Target Object: ' + targetObject);
            System.debug('Original Where Clause: ' + whereClause);

            // Process dynamic date replacements
            whereClause = RI_CommunicationAutomationUtils.processDynamicDates(whereClause);
            System.debug('Processed Where Clause: ' + whereClause);

            // Build the count query
            String countQuery = 'SELECT COUNT() FROM ' + targetObject;

            List<String> conditions = new List<String>();

            // Add the main where clause if it exists
            if (String.isNotBlank(whereClause)) {
                conditions.add('(' + whereClause + ')');
                System.debug('Added main where clause: ' + whereClause);
            }

            // Combine all conditions
            if (!conditions.isEmpty()) {
                countQuery += ' WHERE ' + String.join(conditions, ' AND ');
            }

            System.debug('Final count query for automation ' + automation.Name + ': ' + countQuery);
            System.debug('Number of conditions: ' + conditions.size());
            System.debug('Conditions: ' + conditions);

            // Get the actual records to filter out skipped ones
            String recordsQuery = countQuery.replace('SELECT COUNT()', 'SELECT Id');
            recordsQuery += ' LIMIT 10000'; // Reasonable limit for counting

            System.debug('Records query for filtering: ' + recordsQuery);

            List<SObject> allRecords = Database.query(recordsQuery);
            System.debug('Total records found for automation ' + automation.Name + ': ' + allRecords.size());

            // Filter out records that should be skipped based on Skipped_Automation__c records
            Date currentExecutionDate = Date.today();
            List<SObject> filteredRecords = RI_SkippedAutomationHandler.filterAlreadySkippedRecords(
                automation.Id,
                allRecords,
                currentExecutionDate
            );

            Integer recordCount = filteredRecords.size();
            System.debug(
                'Record count after filtering skipped records for automation ' + automation.Name + ': ' + recordCount
            );

            return recordCount;
        } catch (Exception e) {
            System.debug('Error executing count query for automation ' + automation.Name + ': ' + e.getMessage());
            throw e;
        }
    }
}
