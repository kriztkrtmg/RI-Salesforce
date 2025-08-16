/**
 * @description Controller for the Onboarding Sequence LWC component
 * Handles automation queries and management for different object types
 *
 * @author AI Assistant
 * @date 2025-01-27
 */
public with sharing class RI_OnboardingSequenceController {
    /**
     * @description Gets all active communication automations that apply to a specific record
     * @param recordId The ID of the record (Policy, Account, etc.)
     * @return List of automation data for the record
     */
    @AuraEnabled
    public static List<AutomationData> getRecordAutomations(String recordId) {
        try {
            System.debug('getRecordAutomations called with recordId: ' + recordId);

            if (String.isBlank(recordId)) {
                throw new AuraHandledException('Record ID is required');
            }

            // Determine object type from record ID
            String objectType = getObjectTypeFromId(recordId);
            System.debug('Object type determined: ' + objectType);

            // Get the record to verify it exists and get related data
            SObject record = getRecordById(recordId, objectType);
            System.debug('Record retrieved: ' + (record != null ? record.Id : 'null'));

            if (record == null) {
                throw new AuraHandledException('Record not found');
            }

            // Get all active communication automations for the object type
            List<Communication_Automation__c> automations = [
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
                            Assignee_Field__c
                        FROM Task_Automations__r
                    )
                FROM Communication_Automation__c
                WHERE Is_Active__c = TRUE AND Target_Object__c = :objectType
            ];

            System.debug('Found ' + automations.size() + ' automations for object type: ' + objectType);

            // Debug: Let's also check if there are any automations at all for this object type
            List<Communication_Automation__c> allAutomationsForType = [
                SELECT Id, Name, Target_Object__c, Is_Active__c
                FROM Communication_Automation__c
                WHERE Target_Object__c = :objectType
            ];
            System.debug('Total automations for object type ' + objectType + ': ' + allAutomationsForType.size());
            for (Communication_Automation__c auto : allAutomationsForType) {
                System.debug('Automation: ' + auto.Name + ' | Active: ' + auto.Is_Active__c);
            }

            List<AutomationData> recordAutomations = new List<AutomationData>();

            for (Communication_Automation__c automation : automations) {
                try {
                    // Check if this record matches the automation criteria
                    if (matchesRecordCriteria(automation, record, objectType)) {
                        AutomationData data = buildAutomationData(automation, record, objectType);
                        recordAutomations.add(data);
                    }
                } catch (Exception e) {
                    System.debug('Error processing automation ' + automation.Id + ': ' + e.getMessage());
                    // Continue with other automations
                }
            }

            System.debug('Returning ' + recordAutomations.size() + ' matching automations');
            return recordAutomations;
        } catch (Exception e) {
            System.debug('Error getting record automations: ' + e.getMessage());
            System.debug('Stack trace: ' + e.getStackTraceString());
            throw new AuraHandledException('Error loading automations: ' + e.getMessage());
        }
    }

    /**
     * @description Determines the object type from a Salesforce record ID using getSObjectType()
     * @param recordId The record ID
     * @return The object type (e.g., 'VRNA__Policy__c', 'Account', etc.)
     */
    private static String getObjectTypeFromId(String recordId) {
        try {
            System.debug('Getting object type for recordId: ' + recordId);

            // Use getSObjectType() to determine the object type
            Id recordIdObj = recordId;
            Schema.SObjectType objectType = recordIdObj.getSObjectType();
            String objectTypeName = objectType.getDescribe().getName();

            System.debug('Object type determined: ' + objectTypeName);
            return objectTypeName;
        } catch (Exception e) {
            System.debug('Error in getObjectTypeFromId: ' + e.getMessage());
            throw new AuraHandledException('Invalid record ID format: ' + recordId);
        }
    }

    /**
     * @description Gets a record by ID and object type using dynamic SOQL
     * @param recordId The record ID
     * @param objectType The object type
     * @return The SObject record
     */
    private static SObject getRecordById(String recordId, String objectType) {
        try {
            System.debug('Getting record for object type: ' + objectType);

            // Build dynamic SOQL query based on object type
            String query = buildRecordQuery(objectType);
            query += ' WHERE Id = :recordId LIMIT 1';

            System.debug('Executing query: ' + query);
            List<SObject> records = Database.query(query);

            SObject record = records.isEmpty() ? null : records[0];
            System.debug('Record found: ' + (record != null ? record.Id : 'null'));

            return record;
        } catch (Exception e) {
            System.debug('Error getting record: ' + e.getMessage());
            return null;
        }
    }

    /**
     * @description Builds a dynamic SOQL query based on object type
     * @param objectType The object type
     * @return The SOQL query string
     */
    private static String buildRecordQuery(String objectType) {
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
     * @param record The record
     * @param objectType The object type
     * @return True if the record matches the criteria
     */
    private static Boolean matchesRecordCriteria(
        Communication_Automation__c automation,
        SObject record,
        String objectType
    ) {
        try {
            if (String.isBlank(automation.Where_Clause__c)) {
                return true; // No criteria means all records match
            }

            // Build the query with the record ID constraint
            String query = 'SELECT Id FROM ' + objectType + ' WHERE Id = \'' + record.Id + '\'';

            if (String.isNotBlank(automation.Where_Clause__c)) {
                query += ' AND ' + automation.Where_Clause__c;
            }

            List<SObject> matchingRecords = Database.query(query);
            return !matchingRecords.isEmpty();
        } catch (Exception e) {
            System.debug('Error checking record criteria: ' + e.getMessage());
            return false; // If there's an error in the query, don't include this automation
        }
    }

    /**
     * @description Builds automation data for the LWC
     * @param automation The automation record
     * @param record The record
     * @param objectType The object type
     * @return AutomationData object
     */
    private static AutomationData buildAutomationData(
        Communication_Automation__c automation,
        SObject record,
        String objectType
    ) {
        System.debug('Building automation data for: ' + automation.Name);

        AutomationData data = new AutomationData();

        data.id = automation.Id;
        data.name = automation.Name;
        data.description = automation.Description__c;
        data.lifecycleStage = automation.Lifecycle_Stage__c;
        data.scheduleFrequency = automation.Schedule_Frequency__c;
        data.executionTime = automation.Next_Execution_Time__c; // Use Execution_Time__c instead of Next_Execution_Time__c
        data.isActive = automation.Is_Active__c;
        data.isCompleted = automation.Last_Execution_Time__c != null;

        System.debug('Execution time: ' + data.executionTime);

        // Format execution date
        if (automation.Execution_Time__c != null) {
            data.formattedExecutionDate = automation.Execution_Time__c.format('dd MMM, yyyy');
            System.debug('Formatted execution date: ' + data.formattedExecutionDate);
        }

        // Get email template info
        if (!automation.Email_Automations__r.isEmpty()) {
            Email_Automation__c emailAuto = automation.Email_Automations__r[0];
            data.emailTemplateId = emailAuto.Email_Template__c;
            data.senderType = emailAuto.Sender_Type__c;
            data.recipientType = emailAuto.Recipient_Type__c;

            // Get email template name separately if needed
            if (String.isNotBlank(emailAuto.Email_Template__c)) {
                try {
                    EmailTemplate template = [
                        SELECT Name
                        FROM EmailTemplate
                        WHERE Id = :emailAuto.Email_Template__c
                        LIMIT 1
                    ];
                    data.emailTemplateName = template.Name;
                } catch (Exception e) {
                    data.emailTemplateName = 'Unknown Template';
                }
            }
        }

        // Get the current onboarding status for this automation and record
        try {
            System.debug(
                '=== Getting onboarding status for automation: ' + automation.Id + ', record: ' + record.Id + ' ==='
            );
            data.isOnboardingEnabled = RI_OnboardingAutomationController.getOnboardingStatus(automation.Id, record.Id);
            System.debug(
                'Onboarding status result: ' + data.isOnboardingEnabled + ' for automation: ' + automation.Name
            );
        } catch (Exception e) {
            System.debug('Error getting onboarding status: ' + e.getMessage());
            System.debug('Stack trace: ' + e.getStackTraceString());
            data.isOnboardingEnabled = true; // Default to enabled if there's an error
        }

        // Determine status class for styling
        if (data.isCompleted) {
            data.statusClass = 'status-completed';
        } else if (data.isActive) {
            data.statusClass = 'status-active';
        } else {
            data.statusClass = 'status-pending';
        }

        System.debug('Built automation data: ' + data);
        return data;
    }

    /**
     * @description Gets the email template description for the automation
     * @param automation The automation record
     * @return The email template description
     */
    private static String getEmailTemplateDescription(Communication_Automation__c automation) {
        if (!automation.Email_Automations__r.isEmpty()) {
            Email_Automation__c emailAuto = automation.Email_Automations__r[0];
            if (String.isNotBlank(emailAuto.Email_Template__c)) {
                try {
                    EmailTemplate template = [
                        SELECT Name
                        FROM EmailTemplate
                        WHERE Id = :emailAuto.Email_Template__c
                        LIMIT 1
                    ];
                    return 'Email Template: ' + template.Name;
                } catch (Exception e) {
                    return 'Email Template: Unknown Template';
                }
            }
        }
        return 'No Email Template';
    }

    /**
     * @description Toggles automation for a specific record
     * @param automationId The automation ID
     * @param recordId The record ID
     * @param isEnabled Whether to enable or disable the automation
     */
    @AuraEnabled
    public static Boolean toggleAutomationForRecord(String automationId, String recordId, Boolean isEnabled) {
        try {
            if (String.isBlank(automationId) || String.isBlank(recordId)) {
                throw new AuraHandledException('Automation ID and Record ID are required');
            }

            // Determine object type from record ID
            String objectType = getObjectTypeFromId(recordId);

            System.debug(
                'Toggle automation ' +
                    automationId +
                    ' for record ' +
                    recordId +
                    ' (type: ' +
                    objectType +
                    ') to ' +
                    isEnabled
            );

            // Use the RI_OnboardingAutomationController to handle the toggle
            Boolean success = RI_OnboardingAutomationController.handleOnboardingToggle(
                automationId,
                recordId,
                objectType,
                isEnabled
            );

            if (success) {
                System.debug('Successfully toggled automation for record');
            } else {
                System.debug('Failed to toggle automation for record');
            }

            return success;
        } catch (Exception e) {
            System.debug('Error toggling automation: ' + e.getMessage());
            System.debug('Stack trace: ' + e.getStackTraceString());
            throw new AuraHandledException('Error updating automation: ' + e.getMessage());
        }
    }

    /**
     * @description Gets email template preview for a record
     * @param templateId The email template ID
     * @param recordId The record ID
     * @return EmailPreviewData object
     */
    @AuraEnabled
    public static EmailPreviewData getEmailTemplatePreview(String templateId, String recordId, String recipientType) {
        try {
            if (String.isBlank(templateId) || String.isBlank(recordId)) {
                throw new AuraHandledException('Template ID and Record ID are required');
            }

            // Determine the appropriate contact based on recipient type and record type
            Id contactId = getContactForEmailTemplate(recordId);

            // Use renderStoredEmailTemplate to get the rendered email with merge fields replaced
            Messaging.SingleEmailMessage result = Messaging.renderStoredEmailTemplate(templateId, contactId, recordId);

            EmailPreviewData preview = new EmailPreviewData();
            preview.subject = result.getSubject();
            preview.body = result.getHtmlBody() != null ? result.getHtmlBody() : result.getPlainTextBody();

            return preview;
        } catch (Exception e) {
            System.debug('Error getting email preview: ' + e.getMessage());
            throw new AuraHandledException('Error loading email preview: ' + e.getMessage());
        }
    }

    /**
     * @description Gets the appropriate contact for email template rendering using existing logic
     * @param recordId The ID of the record (Policy, Account, etc.)
     * @return Id The contact ID to use for email template rendering
     */
    private static Id getContactForEmailTemplate(String recordId) {
        try {
            // Use the existing getContacts method from RI_MessagingController
            List<Contact> contacts = RI_MessagingController.getContacts(recordId);

            if (!contacts.isEmpty()) {
                // Return the first contact (most relevant for email template rendering)
                return contacts[0].Id;
            }

            return null;
        } catch (Exception e) {
            System.debug('Error getting contact for email template: ' + e.getMessage());
            return null;
        }
    }

    /**
     * @description Data transfer object for automation information
     */
    public class AutomationData {
        @AuraEnabled
        public String id;
        @AuraEnabled
        public String name;
        @AuraEnabled
        public String description;
        @AuraEnabled
        public String lifecycleStage;
        @AuraEnabled
        public String scheduleFrequency;
        @AuraEnabled
        public DateTime executionTime;
        @AuraEnabled
        public Boolean isActive;
        @AuraEnabled
        public Boolean isCompleted;
        @AuraEnabled
        public String appliesTo;
        @AuraEnabled
        public String formattedExecutionDate;
        @AuraEnabled
        public String emailTemplateId;
        @AuraEnabled
        public String emailTemplateName;
        @AuraEnabled
        public String senderType;
        @AuraEnabled
        public String recipientType;
        @AuraEnabled
        public String statusClass;
        @AuraEnabled
        public Boolean isOnboardingEnabled;
    }

    /**
     * @description Data transfer object for email preview
     */
    public class EmailPreviewData {
        @AuraEnabled
        public String subject;
        @AuraEnabled
        public String body;
    }

    /**
     * @description Reschedules an automation by creating a record-specific clone and skipping the original
     * @param automationId The ID of the automation to reschedule
     * @param recordId The ID of the record
     * @param newExecutionDateTime The new execution date and time
     * @return String The ID of the new automation
     */
    @AuraEnabled
    public static String rescheduleAutomation(String automationId, String recordId, String newExecutionDateTime) {
        try {
            System.debug(
                'Rescheduling automation: ' + automationId + ' for record: ' + recordId + ' to: ' + newExecutionDateTime
            );
            return createRecordSpecificAutomation(automationId, recordId, newExecutionDateTime, false);
        } catch (Exception e) {
            System.debug('Error rescheduling automation: ' + e.getMessage());
            System.debug('Stack trace: ' + e.getStackTraceString());
            throw new AuraHandledException('Error rescheduling automation: ' + e.getMessage());
        }
    }

    /**
     * @description Creates a record-specific automation and skips the original for that record
     * @param automationId The ID of the automation to clone
     * @param recordId The ID of the record
     * @param executionDateTime The execution date and time (null for immediate execution)
     * @param isImmediate Whether this is for immediate execution
     * @return String The ID of the new automation
     */
    @AuraEnabled
    public static String createRecordSpecificAutomation(
        String automationId,
        String recordId,
        String executionDateTime,
        Boolean isImmediate
    ) {
        try {
            System.debug(
                'Creating record-specific automation: ' +
                    automationId +
                    ' for record: ' +
                    recordId +
                    ', execution: ' +
                    executionDateTime +
                    ', immediate: ' +
                    isImmediate
            );

            // Get the original automation
            Communication_Automation__c originalAutomation = [
                SELECT
                    Id,
                    Name,
                    Target_Object__c,
                    Lifecycle_Stage__c,
                    Schedule_Frequency__c,
                    Execution_Time__c,
                    Is_Active__c,
                    Next_Execution_Time__c,
                    Description__c,
                    Where_Clause__c,
                    Included_Agents__c,
                    Excluded_Agents__c,
                    Included_Agencies__c,
                    Excluded_Agencies__c,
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
                            Assignee_Field__c
                        FROM Task_Automations__r
                    )
                FROM Communication_Automation__c
                WHERE Id = :automationId
            ];

            // Parse the execution date/time
            DateTime executionTime;
            String automationName;
            String automationDescription;

            if (isImmediate) {
                executionTime = DateTime.now();
                automationName = originalAutomation.Name + ' (Immediate)';
                automationDescription = originalAutomation.Description__c + ' (Triggered immediately)';
            } else {
                try {
                    // Handle ISO format (e.g., "2025-08-18T03:15:00.000Z")
                    if (executionDateTime.contains('T')) {
                        // Convert ISO format to Apex format
                        String[] parts = executionDateTime.split('T');
                        String datePart = parts[0];
                        String timePart = parts[1].substring(0, 8); // Remove timezone and milliseconds

                        // Apex expects format: YYYY-MM-DD HH:MM:SS
                        String apexDateTime = datePart + ' ' + timePart;
                        executionTime = DateTime.valueOf(apexDateTime);
                    } else {
                        // Regular format
                        executionTime = DateTime.valueOf(executionDateTime);
                    }
                } catch (Exception e) {
                    System.debug('Error parsing datetime: ' + executionDateTime + ' - ' + e.getMessage());
                    throw new AuraHandledException('Invalid date/time format. Please select a valid date and time.');
                }
                automationName = originalAutomation.Name + ' (Rescheduled)';
                automationDescription = originalAutomation.Description__c + ' (Rescheduled for specific record)';
            }

            // Create a record-specific where clause
            String recordSpecificWhereClause = 'Id = \'' + recordId + '\'';

            // Create the new automation (clone)
            Communication_Automation__c newAutomation = new Communication_Automation__c(
                Name = automationName,
                Target_Object__c = originalAutomation.Target_Object__c,
                Lifecycle_Stage__c = originalAutomation.Lifecycle_Stage__c,
                Schedule_Frequency__c = 'Once', // Set to once since it's record-specific
                Execution_Time__c = executionTime,
                Next_Execution_Time__c = executionTime, // Set next execution time to the same as execution time
                Is_Active__c = true,
                Description__c = automationDescription,
                Where_Clause__c = recordSpecificWhereClause,
                // Remove agent/agency filters for record-specific automation
                Included_Agents__c = null,
                Excluded_Agents__c = null,
                Included_Agencies__c = null,
                Excluded_Agencies__c = null
            );

            try {
                insert newAutomation;
            } catch (DmlException e) {
                System.debug('DML Error inserting automation: ' + e.getMessage());
                System.debug('Fields with errors: ' + e.getDmlFieldNames(0));
                throw new AuraHandledException('Error creating automation: ' + e.getDmlMessage(0));
            }

            // Clone the related automation records
            List<SObject> relatedRecords = new List<SObject>();

            // Email automations
            for (Email_Automation__c emailAuto : originalAutomation.Email_Automations__r) {
                Email_Automation__c newEmailAuto = new Email_Automation__c(
                    Communication_Automation__c = newAutomation.Id,
                    Email_Template__c = emailAuto.Email_Template__c,
                    Sender_Type__c = emailAuto.Sender_Type__c,
                    Recipient_Type__c = emailAuto.Recipient_Type__c,
                    Contact_Field__c = emailAuto.Contact_Field__c
                );
                relatedRecords.add(newEmailAuto);
            }

            // SMS automations
            for (SMS_Automation__c smsAuto : originalAutomation.SMS_Automations__r) {
                SMS_Automation__c newSmsAuto = new SMS_Automation__c(
                    Communication_Automation__c = newAutomation.Id,
                    SMS_Template__c = smsAuto.SMS_Template__c,
                    Recipient_Type__c = smsAuto.Recipient_Type__c,
                    Phone_Field__c = smsAuto.Phone_Field__c,
                    Custom_Message__c = smsAuto.Custom_Message__c
                );
                relatedRecords.add(newSmsAuto);
            }

            // Task automations
            for (Task_Automation__c taskAuto : originalAutomation.Task_Automations__r) {
                Task_Automation__c newTaskAuto = new Task_Automation__c(
                    Communication_Automation__c = newAutomation.Id,
                    Task_Subject__c = taskAuto.Task_Subject__c,
                    Task_Description__c = taskAuto.Task_Description__c,
                    Task_Type__c = taskAuto.Task_Type__c,
                    Task_Priority__c = taskAuto.Task_Priority__c,
                    Assignee_Type__c = taskAuto.Assignee_Type__c,
                    Assignee_Field__c = taskAuto.Assignee_Field__c
                );
                relatedRecords.add(newTaskAuto);
            }

            if (!relatedRecords.isEmpty()) {
                try {
                    insert relatedRecords;
                } catch (DmlException e) {
                    System.debug('DML Error inserting related records: ' + e.getMessage());
                    throw new AuraHandledException('Error creating automation components: ' + e.getDmlMessage(0));
                }
            }

            // Create a skipped automation record for the original automation using the existing toggle method
            Date originalNextExecutionDate = RI_SkippedAutomationHandler.getNextExecutionDate(originalAutomation.Id);
            RI_SkippedAutomationHandler.toggleSkippedAutomation(
                originalAutomation.Id,
                recordId,
                originalAutomation.Target_Object__c,
                originalNextExecutionDate,
                true // Set as active to skip this record
            );

            // Handle execution based on type
            if (isImmediate) {
                // Execute the automation immediately by running the batch job
                Database.executeBatch(new RI_CommAutomationScheduler(newAutomation.Id), 10);

                // Deactivate the temporary automation after execution
                newAutomation.Is_Active__c = false;
                update newAutomation;
            } else {
                // Schedule the new automation
                if (newAutomation.Is_Active__c) {
                    String jobId = RI_CommAutomationScheduler.scheduleAutomation(newAutomation);
                    System.debug('New automation scheduled with job ID: ' + jobId);
                }
            }

            System.debug('Record-specific automation created successfully. New automation ID: ' + newAutomation.Id);
            return newAutomation.Id;
        } catch (Exception e) {
            System.debug('Error creating record-specific automation: ' + e.getMessage());
            System.debug('Stack trace: ' + e.getStackTraceString());
            throw new AuraHandledException('Error creating record-specific automation: ' + e.getMessage());
        }
    }

    /**
     * @description Triggers an automation immediately for a specific record
     * @param automationId The ID of the automation to trigger
     * @param recordId The ID of the record
     * @return Boolean True if successful
     */
    @AuraEnabled
    public static Boolean triggerAutomationImmediately(String automationId, String recordId) {
        try {
            System.debug('Triggering automation immediately: ' + automationId + ' for record: ' + recordId);
            String newAutomationId = createRecordSpecificAutomation(automationId, recordId, null, true);
            return newAutomationId != null;
        } catch (Exception e) {
            System.debug('Error triggering automation immediately: ' + e.getMessage());
            throw new AuraHandledException('Error triggering automation: ' + e.getMessage());
        }
    }
}
