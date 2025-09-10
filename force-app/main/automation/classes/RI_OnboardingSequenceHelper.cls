/**
 * @description Helper class for onboarding sequence operations to reduce complexity
 * @author Binod Mishra
 * @date 2025-01-27
 */
public with sharing class RI_OnboardingSequenceHelper {
    /**
     * @description Validates that record ID is not blank
     * @param recordId The record ID to validate
     */
    public static void validateRecordId(String recordId) {
        if (String.isBlank(recordId)) {
            throw new AuraHandledException('Record ID is required');
        }
    }

    /**
     * @description Validates that record exists and Communication_Automation__c is accessible
     * @param record The record to validate
     */
    public static void validateRecord(SObject record) {
        if (record == null || !Schema.sObjectType.Communication_Automation__c.isAccessible()) {
            throw new AuraHandledException('Record not found');
        }
    }

    /**
     * @description Gets active automations for the specified object type
     * @param objectType The object type
     * @return List<Communication_Automation__c> List of active automations
     */
    @SuppressWarnings('PMD.ApexCRUDViolation')
    public static List<Communication_Automation__c> getActiveAutomationsForObjectType(String objectType) {
        if (!Schema.sObjectType.Communication_Automation__c.isAccessible()) {
            return new List<Communication_Automation__c>();
        }

        return [
            SELECT
                Id,
                Name,
                Target_Object__c,
                Lifecycle_Stage__c,
                Schedule_Frequency__c,
                Execution_Time__c,
                Is_Active__c,
                Description__c,
                Where_Clause__c,
                Last_Execution_Time__c,
                Next_Execution_Time__c,
                Is_Reschedule__c,
                Reschedule_Reason__c,
                (
                    SELECT Id, Email_Template__c, Sender_Type__c, Recipient_Type__c, Contact_Field__c
                    FROM Email_Automations__r
                ),
                (
                    SELECT Id, SMS_Template__c, Recipient_Type__c, Phone_Field__c, Custom_Message__c
                    FROM SMS_Automations__r
                ),
                (
                    SELECT
                        Id,
                        Task_Subject__c,
                        Task_Description__c,
                        Task_Type__c,
                        Task_Priority__c,
                        Assignee_Type__c,
                        Assignee_Queue__c
                    FROM Task_Automations__r
                )
            FROM Communication_Automation__c
            WHERE Is_Active__c = TRUE AND Target_Object__c = :objectType AND Schedule_Frequency__c != 'Immediate'
        ];
    }

    /**
     * @description Builds the list of automation data for the record
     * @param automations List of automations
     * @param record The record
     * @param objectType The object type
     * @return List<AutomationData> List of automation data
     */
    public static List<RI_OnboardingSequenceController.AutomationData> buildRecordAutomationsList(
        List<Communication_Automation__c> automations,
        SObject record,
        String objectType
    ) {
        List<RI_OnboardingSequenceController.AutomationData> recordAutomations = new List<RI_OnboardingSequenceController.AutomationData>();

        for (Communication_Automation__c automation : automations) {
            try {
                if (matchesRecordCriteria(automation, record, objectType)) {
                    RI_OnboardingSequenceController.AutomationData data = buildAutomationData(
                        automation,
                        record,
                        objectType
                    );
                    recordAutomations.add(data);
                }
            } catch (Exception e) {
                Logger.error('Error building automation data: ' + e.getMessage(), e);
            }
        }

        return recordAutomations;
    }

    /**
     * @description Determines the object type from a Salesforce record ID using getSObjectType()
     * @param recordId The record ID
     * @return The object type (e.g., 'VRNA__Policy__c', 'Account', etc.)
     */
    public static String getObjectTypeFromId(String recordId) {
        try {
            // Use getSObjectType() to determine the object type
            Id recordIdObj = recordId;
            Schema.SObjectType objectType = recordIdObj.getSObjectType();
            String objectTypeName = objectType.getDescribe().getName();

            return objectTypeName;
        } catch (Exception e) {
            throw new AuraHandledException('Invalid record ID format: ' + recordId);
        }
    }

    /**
     * @description Gets a record by ID and object type using dynamic SOQL
     * @param recordId The record ID
     * @param objectType The object type
     * @return The SObject record
     */
    @SuppressWarnings('PMD.ApexSOQLInjection')
    public static SObject getRecordById(String recordId, String objectType) {
        try {
            // Build dynamic SOQL query based on object type
            String query = buildRecordQuery(objectType);
            query += ' WHERE Id = :recordId LIMIT 1';

            List<SObject> records = Database.query(query);

            SObject record = records.isEmpty() ? null : records[0];

            return record;
        } catch (Exception e) {
            return null;
        }
    }

    /**
     * @description Builds a dynamic SOQL query based on object type
     * @param objectType The object type
     * @return The SOQL query string
     */
    public static String buildRecordQuery(String objectType) {
        switch on objectType {
            when 'VRNA__Policy__c' {
                return 'SELECT Id, Name, VRNA__Account__c, VRNA__Account__r.Name, VRNA__Policy_Number__c FROM VRNA__Policy__c';
            }
            when 'Account' {
                return 'SELECT Id, Name, Type, Industry FROM Account';
            }
            when 'Contact' {
                return 'SELECT Id, Name, Email, AccountId, Account.Name FROM Contact';
            }
            when 'Opportunity' {
                return 'SELECT Id, Name, AccountId, Account.Name, StageName, Amount FROM Opportunity';
            }
            when 'Lead' {
                return 'SELECT Id, Name, Email, Company, Status FROM Lead';
            }
            when else {
                // For any other object type, try to get basic fields
                return 'SELECT Id, Name FROM ' + objectType;
            }
        }
    }

    /**
     * @description Checks if a record matches the automation criteria
     * @param automation The automation configuration
     * @param record The record to check
     * @param objectType The object type
     * @return Boolean True if the record matches the criteria
     */
    @SuppressWarnings('PMD.ApexSOQLInjection')
    public static Boolean matchesRecordCriteria(
        Communication_Automation__c automation,
        SObject record,
        String objectType
    ) {
        try {
            Logger.info(
                'Checking record criteria for automation: ' +
                    automation.Name +
                    ', record: ' +
                    record.Id +
                    ', object type: ' +
                    objectType
            );

            if (automation == null || record == null || String.isBlank(objectType)) {
                Logger.warn('Invalid parameters for record criteria check');
                return false;
            }

            String whereClause = automation.Where_Clause__c;
            if (String.isBlank(whereClause)) {
                Logger.info('No where clause specified, record matches by default');
                return true;
            }

            Logger.info('Processing where clause: ' + whereClause);

            // Process dynamic date expressions
            String processedWhereClause = RI_CommunicationAutomationUtils.processDynamicDates(whereClause);
            Logger.info('Processed where clause: ' + processedWhereClause);

            // Append communication flags for relevant objects
            String finalWhereClause = RI_CommAutomationSchedulerHelper.appendCommunicationFlags(
                processedWhereClause,
                objectType
            );
            Logger.info('Final where clause: ' + finalWhereClause);

            // Build and execute the query to check if the record matches
            String query = buildRecordQuery(objectType);
            query += ' WHERE Id = \'' + record.Id + '\' AND (' + finalWhereClause + ') LIMIT 1';

            Logger.info('Executing criteria query: ' + query);

            List<SObject> matchingRecords = Database.query(query);

            Boolean matches = !matchingRecords.isEmpty();
            Logger.info(
                'Record ' +
                    record.Id +
                    ' matches criteria: ' +
                    matches +
                    ' (found ' +
                    matchingRecords.size() +
                    ' matching records)'
            );

            return matches;
        } catch (Exception e) {
            Logger.error('Error checking record criteria: ' + e.getMessage(), e);
            return false;
        }
    }

    /**
     * @description Builds automation data for a record
     * @param automation The automation configuration
     * @param record The record
     * @param objectType The object type
     * @return AutomationData The automation data
     */
    public static RI_OnboardingSequenceController.AutomationData buildAutomationData(
        Communication_Automation__c automation,
        SObject record,
        String objectType
    ) {
        RI_OnboardingSequenceController.AutomationData data = new RI_OnboardingSequenceController.AutomationData();

        data.id = automation.Id;
        data.name = automation.Name;
        data.description = automation.Description__c;
        data.lifecycleStage = automation.Lifecycle_Stage__c;
        data.scheduleFrequency = automation.Schedule_Frequency__c;
        data.executionTime = automation.Execution_Time__c;
        data.isActive = automation.Is_Active__c;
        data.isCompleted = automation.Last_Execution_Time__c != null;
        data.appliesTo = objectType;
        data.formattedExecutionDate = formatExecutionDate(automation.Execution_Time__c);
        data.statusClass = getStatusClass(automation);
        data.isOnboardingEnabled = RI_OnboardingAutomationController.getOnboardingStatus(automation.Id, record.Id);
        data.isReschedule = automation.Is_Reschedule__c;
        data.rescheduleReason = automation.Reschedule_Reason__c;

        // Set email configuration if available
        if (!automation.Email_Automations__r.isEmpty()) {
            Email_Automation__c emailAuto = automation.Email_Automations__r[0];
            data.emailTemplateId = emailAuto.Email_Template__c;
            data.emailTemplateName = getEmailTemplateName(emailAuto.Email_Template__c);
            data.senderType = emailAuto.Sender_Type__c;
            data.recipientType = emailAuto.Recipient_Type__c;
            data.hasEmail = true;
        } else {
            data.hasEmail = false;
        }

        // Set SMS configuration if available
        if (!automation.SMS_Automations__r.isEmpty()) {
            SMS_Automation__c smsAuto = automation.SMS_Automations__r[0];
            data.smsTemplateId = smsAuto.SMS_Template__c;
            data.smsTemplateName = getSMSTemplateName(smsAuto.SMS_Template__c);
            data.smsRecipientType = smsAuto.Recipient_Type__c;
            data.smsPhoneField = smsAuto.Phone_Field__c;
            data.smsCustomMessage = smsAuto.Custom_Message__c;
            data.hasSMS = true;
        } else {
            data.hasSMS = false;
        }

        // Set Task configuration if available
        if (!automation.Task_Automations__r.isEmpty()) {
            Task_Automation__c taskAuto = automation.Task_Automations__r[0];
            data.taskSubject = taskAuto.Task_Subject__c;
            data.taskDescription = taskAuto.Task_Description__c;
            data.taskType = taskAuto.Task_Type__c;
            data.taskPriority = taskAuto.Task_Priority__c;
            data.taskAssigneeType = taskAuto.Assignee_Type__c;
            data.taskAssigneeQueue = taskAuto.Assignee_Queue__c;
            data.hasTask = true;
        } else {
            data.hasTask = false;
        }

        return data;
    }

    /**
     * @description Formats execution date for display
     * @param executionTime The execution time
     * @return String Formatted execution date
     */
    private static String formatExecutionDate(DateTime executionTime) {
        if (executionTime == null) {
            return 'Not scheduled';
        }

        String timezone = UserInfo.getTimeZone().getID();
        return executionTime.format('MMM dd, yyyy h:mm a', timezone);
    }

    /**
     * @description Gets the status class for the automation
     * @param automation The automation
     * @return String The status class
     */
    private static String getStatusClass(Communication_Automation__c automation) {
        if (!automation.Is_Active__c) {
            return 'inactive';
        }
        if (automation.Last_Execution_Time__c != null) {
            return 'completed';
        }
        return 'active';
    }

    /**
     * @description Gets the email template name
     * @param templateId The template ID
     * @return String The template name
     */
    private static String getEmailTemplateName(Id templateId) {
        if (templateId == null || !Schema.sObjectType.EmailTemplate.isAccessible()) {
            return '';
        }

        try {
            EmailTemplate template = [SELECT Name FROM EmailTemplate WHERE Id = :templateId LIMIT 1];
            return template.Name;
        } catch (Exception e) {
            return 'Template not found';
        }
    }

    /**
     * @description Gets SMS template name by ID
     * @param templateId The SMS template ID
     * @return String The SMS template name
     */
    private static String getSMSTemplateName(Id templateId) {
        if (templateId == null) {
            return '';
        }

        try {
            // SMS templates in Salesforce are typically stored in EmailTemplate with specific criteria
            // or in a custom SMS template object. For now, return a generic name.
            return 'SMS Template';
        } catch (Exception e) {
            return 'SMS Template not found';
        }
    }
}
