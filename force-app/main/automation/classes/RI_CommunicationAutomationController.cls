/**
 * @description Controller for Communication Automation LWC
 *              Handles saving automation configurations including email, SMS, and task settings
 * @author AI Assistant
 */
public with sharing class RI_CommunicationAutomationController {
    /**
     * @description Data transfer object for automation configuration
     */
    public class AutomationData {
        @AuraEnabled
        public String automationName { get; set; }
        @AuraEnabled
        public String targetObject { get; set; }
        @AuraEnabled
        public String lifecycleStage { get; set; }
        @AuraEnabled
        public String scheduleFrequency { get; set; }
        @AuraEnabled
        public String executionTime { get; set; }
        @AuraEnabled
        public Boolean isActive { get; set; }
        @AuraEnabled
        public String description { get; set; }
        @AuraEnabled
        public String whereClause { get; set; }

        // Email configuration
        @AuraEnabled
        public Boolean enableEmail { get; set; }
        @AuraEnabled
        public String emailTemplateId { get; set; }
        @AuraEnabled
        public String emailSenderType { get; set; }
        @AuraEnabled
        public String emailRecipientType { get; set; }
        @AuraEnabled
        public String emailContactField { get; set; }

        // SMS configuration
        @AuraEnabled
        public Boolean enableSMS { get; set; }
        @AuraEnabled
        public String smsTemplate { get; set; }
        @AuraEnabled
        public String smsRecipientType { get; set; }
        @AuraEnabled
        public String smsPhoneField { get; set; }
        @AuraEnabled
        public String smsCustomMessage { get; set; }

        // Task configuration
        @AuraEnabled
        public Boolean enableTask { get; set; }
        @AuraEnabled
        public String taskSubject { get; set; }
        @AuraEnabled
        public String taskType { get; set; }
        @AuraEnabled
        public String taskPriority { get; set; }
        @AuraEnabled
        public String taskAssigneeType { get; set; }
        @AuraEnabled
        public String taskAssigneeField { get; set; }
        @AuraEnabled
        public String taskDescription { get; set; }

        // Agent and Agency filtering
        @AuraEnabled
        public String includedAgents { get; set; }
        @AuraEnabled
        public String excludedAgents { get; set; }
        @AuraEnabled
        public String includedAgencies { get; set; }
        @AuraEnabled
        public String excludedAgencies { get; set; }
    }

    /**
     * @description Saves a communication automation with its related configurations
     * @param automationData The automation configuration data
     * @return String The ID of the created automation
     */
    @AuraEnabled
    public static String saveAutomation(AutomationData automationData) {
        try {
            System.debug('=== SAVING AUTOMATION ===');
            System.debug('Automation Name: ' + automationData.automationName);
            System.debug('Schedule Frequency: ' + automationData.scheduleFrequency);
            System.debug('Is Active (from data): ' + automationData.isActive);

            // Validate input
            if (automationData == null) {
                System.debug('Throwing AuraHandledException for null data');
                throw new AuraHandledException('Automation data is required.');
            }

            // Note: Is_Active__c field is not available in the org, so we'll skip it for now
            // TODO: Deploy the Is_Active__c field to the org when possible

            // Validate execution time for Daily frequency
            if (automationData.scheduleFrequency == 'Daily' && String.isBlank(automationData.executionTime)) {
                throw new AuraHandledException('Execution Time is required for Daily frequency automations.');
            }

            // Parse execution time if needed
            DateTime parsedExecutionTime = null;
            if (automationData.scheduleFrequency == 'Daily') {
                parsedExecutionTime = parseDateTime(automationData.executionTime);
            } else {
                parsedExecutionTime = DateTime.now();
            }

            // Create the main automation record
            // Note: Execution_Time__c is stored in the user's timezone for consistency
            Communication_Automation__c automation = new Communication_Automation__c(
                Name = automationData.automationName,
                Target_Object__c = automationData.targetObject,
                Lifecycle_Stage__c = automationData.lifecycleStage,
                Schedule_Frequency__c = automationData.scheduleFrequency,
                Execution_Time__c = parsedExecutionTime,
                Is_Active__c = automationData.isActive,
                Description__c = automationData.description,
                Where_Clause__c = automationData.whereClause,
                Included_Agents__c = automationData.includedAgents,
                Excluded_Agents__c = automationData.excludedAgents,
                Included_Agencies__c = automationData.includedAgencies,
                Excluded_Agencies__c = automationData.excludedAgencies
            );

            System.debug('Automation record before insert - Is_Active__c: ' + automation.Is_Active__c);
            insert automation;
            System.debug('Automation inserted successfully with ID: ' + automation.Id);
            System.debug('Automation record after insert - Is_Active__c: ' + automation.Is_Active__c);

            // Schedule the automation if it's active and not on-demand
            if (automation.Is_Active__c && automationData.scheduleFrequency != 'On Demand') {
                System.debug('Attempting to schedule automation...');
                try {
                    String jobId = RI_CommAutomationScheduler.scheduleAutomation(automation);
                    if (String.isNotBlank(jobId)) {
                        System.debug('Automation scheduled with job ID: ' + jobId);
                    } else {
                        System.debug('Scheduling returned null job ID');
                    }
                } catch (Exception e) {
                    System.debug('Error scheduling automation: ' + e.getMessage());
                    System.debug('Exception type: ' + e.getTypeName());
                    // Don't fail the save operation if scheduling fails
                    // But for "Once" automations, we might want to handle this differently
                    if (automationData.scheduleFrequency == 'Once') {
                        System.debug('Scheduling failed for "Once" automation - this might be expected for past times');
                    }
                }
            } else {
                System.debug(
                    'Not scheduling automation - Is_Active__c: ' +
                        automation.Is_Active__c +
                        ', Frequency: ' +
                        automationData.scheduleFrequency
                );
            }

            // Create related automation records
            List<SObject> relatedRecords = new List<SObject>();

            // Email automation
            if (automationData.enableEmail && String.isNotBlank(automationData.emailTemplateId)) {
                Email_Automation__c emailAuto = new Email_Automation__c(
                    Communication_Automation__c = automation.Id,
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
                    Communication_Automation__c = automation.Id,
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
                    Communication_Automation__c = automation.Id,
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

            System.debug('=== END SAVING AUTOMATION ===');
            return automation.Id;
        } catch (AuraHandledException e) {
            // Re-throw AuraHandledException as-is to preserve the original message
            System.debug('Caught AuraHandledException: ' + e.getMessage());
            throw e;
        } catch (Exception e) {
            System.debug('Error saving automation: ' + e.getMessage());
            System.debug('Exception type: ' + e.getTypeName());
            System.debug('Exception: ' + e.getStackTraceString());
            throw new AuraHandledException('Error saving automation: ' + e.getMessage());
        }
    }

    /**
     * @description Loads an existing automation with its related configurations
     * @param automationId The ID of the automation to load
     * @return AutomationData The automation configuration data
     */
    @AuraEnabled
    public static AutomationData loadAutomation(String automationId) {
        try {
            // Query the main automation with related records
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
                LIMIT 1
            ];

            // Build the automation data object
            AutomationData data = new AutomationData();

            // Initialize all properties to empty/default values
            data.automationName = '';
            data.targetObject = '';
            data.lifecycleStage = '';
            data.scheduleFrequency = 'Daily';
            data.executionTime = '';
            data.isActive = false;
            data.description = '';
            data.whereClause = '';
            data.enableEmail = false;
            data.enableSMS = false;
            data.enableTask = false;
            data.emailTemplateId = '';
            data.emailSenderType = '';
            data.emailRecipientType = '';
            data.emailContactField = '';
            data.smsTemplate = '';
            data.smsRecipientType = '';
            data.smsPhoneField = '';
            data.smsCustomMessage = '';
            data.taskSubject = '';
            data.taskDescription = '';
            data.taskType = '';
            data.taskPriority = '';
            data.taskAssigneeType = '';
            data.taskAssigneeField = '';
            data.includedAgents = '';
            data.excludedAgents = '';
            data.includedAgencies = '';
            data.excludedAgencies = '';

            // If automation is found, populate the data
            if (!automations.isEmpty()) {
                Communication_Automation__c automation = automations[0];

                data.automationName = automation.Name;
                data.targetObject = automation.Target_Object__c;
                data.lifecycleStage = automation.Lifecycle_Stage__c;
                data.scheduleFrequency = automation.Schedule_Frequency__c;
                data.executionTime = automation.Execution_Time__c != null
                    ? automation.Execution_Time__c.format('yyyy-MM-dd\'T\'HH:mm', UserInfo.getTimeZone().getID())
                    : '';
                data.isActive = automation.Is_Active__c;
                data.description = automation.Description__c;
                data.whereClause = automation.Where_Clause__c;
                data.includedAgents = automation.Included_Agents__c;
                data.excludedAgents = automation.Excluded_Agents__c;
                data.includedAgencies = automation.Included_Agencies__c;
                data.excludedAgencies = automation.Excluded_Agencies__c;

                // Email configuration
                if (!automation.Email_Automations__r.isEmpty()) {
                    Email_Automation__c emailAuto = automation.Email_Automations__r[0];
                    data.enableEmail = true;
                    data.emailTemplateId = emailAuto.Email_Template__c;
                    data.emailSenderType = emailAuto.Sender_Type__c;
                    data.emailRecipientType = emailAuto.Recipient_Type__c;
                    data.emailContactField = emailAuto.Contact_Field__c;
                }

                // SMS configuration
                if (!automation.SMS_Automations__r.isEmpty()) {
                    SMS_Automation__c smsAuto = automation.SMS_Automations__r[0];
                    data.enableSMS = true;
                    data.smsTemplate = smsAuto.SMS_Template__c;
                    data.smsRecipientType = smsAuto.Recipient_Type__c;
                    data.smsPhoneField = smsAuto.Phone_Field__c;
                    data.smsCustomMessage = smsAuto.Custom_Message__c;
                }

                // Task configuration
                if (!automation.Task_Automations__r.isEmpty()) {
                    Task_Automation__c taskAuto = automation.Task_Automations__r[0];
                    data.enableTask = true;
                    data.taskSubject = taskAuto.Task_Subject__c;
                    data.taskDescription = taskAuto.Task_Description__c;
                    data.taskType = taskAuto.Task_Type__c;
                    data.taskPriority = taskAuto.Task_Priority__c;
                    data.taskAssigneeType = taskAuto.Assignee_Type__c;
                    data.taskAssigneeField = taskAuto.Assignee_Field__c;
                }
            }

            return data;
        } catch (Exception e) {
            System.debug('Error loading automation: ' + e.getMessage());
            System.debug('Exception: ' + e.getStackTraceString());

            // Return empty data instead of throwing exception
            AutomationData emptyData = new AutomationData();
            emptyData.automationName = '';
            emptyData.targetObject = '';
            emptyData.lifecycleStage = '';
            emptyData.scheduleFrequency = 'Daily';
            emptyData.executionTime = '';
            emptyData.isActive = false;
            emptyData.description = '';
            emptyData.whereClause = '';
            emptyData.enableEmail = false;
            emptyData.enableSMS = false;
            emptyData.enableTask = false;
            emptyData.emailTemplateId = '';
            emptyData.emailSenderType = '';
            emptyData.emailRecipientType = '';
            emptyData.emailContactField = '';
            emptyData.smsTemplate = '';
            emptyData.smsRecipientType = '';
            emptyData.smsPhoneField = '';
            emptyData.smsCustomMessage = '';
            emptyData.taskSubject = '';
            emptyData.taskDescription = '';
            emptyData.taskType = '';
            emptyData.taskPriority = '';
            emptyData.taskAssigneeType = '';
            emptyData.taskAssigneeField = '';

            return emptyData;
        }
    }

    /**
     * @description Updates an existing communication automation with its related configurations
     * @param automationId The ID of the automation to update
     * @param automationData The automation configuration data
     * @return String The ID of the updated automation
     */
    @AuraEnabled
    public static String updateAutomation(String automationId, AutomationData automationData) {
        try {
            // Validate input
            if (automationData == null || String.isBlank(automationId)) {
                throw new AuraHandledException('Automation ID and data are required.');
            }

            // Get the existing automation
            Communication_Automation__c existingAutomation = [
                SELECT Id, Name, Is_Active__c, Schedule_Frequency__c, Execution_Time__c
                FROM Communication_Automation__c
                WHERE Id = :automationId
                LIMIT 1
            ];

            // Validate execution time for Daily frequency
            if (automationData.scheduleFrequency == 'Daily' && String.isBlank(automationData.executionTime)) {
                throw new AuraHandledException('Execution Time is required for Daily frequency automations.');
            }

            // Update the automation
            existingAutomation.Name = automationData.automationName;
            existingAutomation.Target_Object__c = automationData.targetObject;
            existingAutomation.Lifecycle_Stage__c = automationData.lifecycleStage;
            existingAutomation.Schedule_Frequency__c = automationData.scheduleFrequency;
            existingAutomation.Execution_Time__c = automationData.scheduleFrequency == 'Daily'
                ? parseDateTime(automationData.executionTime)
                : existingAutomation.Execution_Time__c;
            existingAutomation.Is_Active__c = automationData.isActive;
            existingAutomation.Description__c = automationData.description;
            existingAutomation.Where_Clause__c = automationData.whereClause;

            // Update agent and agency filters
            existingAutomation.Included_Agents__c = automationData.includedAgents;
            existingAutomation.Excluded_Agents__c = automationData.excludedAgents;
            existingAutomation.Included_Agencies__c = automationData.includedAgencies;
            existingAutomation.Excluded_Agencies__c = automationData.excludedAgencies;

            update existingAutomation;

            // Handle scheduling changes
            handleSchedulingUpdate(existingAutomation, automationData);

            // Update related automation records
            updateRelatedAutomations(automationId, automationData);

            return existingAutomation.Id;
        } catch (AuraHandledException e) {
            throw e;
        } catch (Exception e) {
            System.debug('Error updating automation: ' + e.getMessage());
            System.debug('Exception: ' + e.getStackTraceString());
            throw new AuraHandledException('Error updating automation: ' + e.getMessage());
        }
    }

    /**
     * @description Handles scheduling updates for an automation
     * @param automation The automation record
     * @param automationData The automation data
     */
    private static void handleSchedulingUpdate(Communication_Automation__c automation, AutomationData automationData) {
        try {
            // Remove existing schedule
            RI_CommAutomationScheduler.removeAutomationSchedule(automation.Id);

            // Schedule if active and not on-demand
            if (automation.Is_Active__c && automationData.scheduleFrequency != 'On Demand') {
                String jobId = RI_CommAutomationScheduler.scheduleAutomation(automation);
                if (String.isNotBlank(jobId)) {
                    System.debug('Automation rescheduled with job ID: ' + jobId);
                }
            }
        } catch (Exception e) {
            System.debug('Error handling scheduling update: ' + e.getMessage());
            // Don't fail the update operation if scheduling fails
        }
    }

    /**
     * @description Updates related automation records
     * @param automationId The automation ID
     * @param automationData The automation data
     */
    private static void updateRelatedAutomations(String automationId, AutomationData automationData) {
        try {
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
     * @description Gets available email templates
     * @return List<Map<String, String>> List of email templates with ID and name
     */
    @AuraEnabled(cacheable=true)
    public static List<Map<String, String>> getEmailTemplates() {
        try {
            List<Map<String, String>> templates = new List<Map<String, String>>();

            for (EmailTemplate template : [
                SELECT Id, Name, DeveloperName
                FROM EmailTemplate
                WHERE IsActive = TRUE
                ORDER BY Name
            ]) {
                templates.add(
                    new Map<String, String>{
                        'label' => template.Name,
                        'value' => template.Id,
                        'developerName' => template.DeveloperName
                    }
                );
            }

            return templates;
        } catch (Exception e) {
            System.debug('Error getting email templates: ' + e.getMessage());
            throw new AuraHandledException('Error getting email templates: ' + e.getMessage());
        }
    }

    /**
     * @description Parses a datetime string from the LWC and converts to user's timezone
     * @param dateTimeString The datetime string from the input field (in user's local timezone)
     * @return DateTime The parsed datetime in user's timezone
     */
    private static DateTime parseDateTime(String dateTimeString) {
        if (String.isBlank(dateTimeString)) {
            return null;
        }

        try {
            // The LWC sends datetime-local format: "yyyy-MM-ddTHH:mm" in user's local timezone
            // Parse the date and time components separately
            String[] parts = dateTimeString.split('T');

            if (parts.size() != 2) {
                return null;
            }

            String datePart = parts[0];
            String timePart = parts[1];

            // Parse date (yyyy-MM-dd)
            String[] dateComponents = datePart.split('-');
            if (dateComponents.size() != 3) {
                return null;
            }

            Integer year = Integer.valueOf(dateComponents[0]);
            Integer month = Integer.valueOf(dateComponents[1]);
            Integer day = Integer.valueOf(dateComponents[2]);

            // Parse time (HH:mm:ss.SSSZ or HH:mm)
            // Handle both formats: "05:32:00.000Z" and "05:32"
            String timeOnly = timePart;
            if (timePart.contains('.')) {
                // Remove milliseconds and timezone: "05:32:00.000Z" -> "05:32:00"
                timeOnly = timePart.substring(0, timePart.indexOf('.'));
            } else if (timePart.endsWith('Z')) {
                // Remove timezone: "05:32:00Z" -> "05:32:00"
                timeOnly = timePart.substring(0, timePart.length() - 1);
            }

            String[] timeComponents = timeOnly.split(':');
            if (timeComponents.size() < 2) {
                return null;
            }

            Integer hour = Integer.valueOf(timeComponents[0]);
            Integer minute = Integer.valueOf(timeComponents[1]);

            // Create DateTime object in user's timezone
            // Note: DateTime.newInstance creates the datetime in the user's timezone
            return DateTime.newInstance(year, month, day, hour, minute, 0);
        } catch (Exception e) {
            return null;
        }
    }

    /**
     * @description Manually triggers an automation for testing purposes
     * @param automationId The ID of the automation to trigger
     * @return String Success message
     */
    @AuraEnabled
    public static String triggerAutomation(String automationId) {
        try {
            if (String.isBlank(automationId)) {
                throw new AuraHandledException('Automation ID is required.');
            }

            // Get the automation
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
                LIMIT 1
            ];

            if (automations.isEmpty()) {
                throw new AuraHandledException('Automation not found.');
            }

            Communication_Automation__c automation = automations[0];

            if (!automation.Is_Active__c) {
                throw new AuraHandledException('Automation is not active.');
            }

            // Process the automation
            RI_CommunicationAutomationEngine.processAutomation(automation);

            return 'Automation "' + automation.Name + '" triggered successfully.';
        } catch (AuraHandledException e) {
            throw e;
        } catch (Exception e) {
            System.debug('Error triggering automation: ' + e.getMessage());
            System.debug('Exception: ' + e.getStackTraceString());
            throw new AuraHandledException('Error triggering automation: ' + e.getMessage());
        }
    }

    /**
     * @description Retrieves all communication automations ordered by creation date
     * @return List<Communication_Automation__c> List of all automations
     */
    @AuraEnabled
    public static List<Communication_Automation__c> getAllAutomations() {
        try {
            System.debug('=== GETTING ALL AUTOMATIONS ===');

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
                ORDER BY CreatedDate DESC
            ];

            System.debug('Found ' + automations.size() + ' automations');
            for (Communication_Automation__c automation : automations) {
                System.debug('Automation: ' + automation.Name + ' - Is_Active__c: ' + automation.Is_Active__c);
            }

            return automations;
        } catch (Exception e) {
            System.debug('Error retrieving automations: ' + e.getMessage());
            System.debug('Exception: ' + e.getStackTraceString());
            throw new AuraHandledException('Error retrieving automations: ' + e.getMessage());
        }
    }

    /**
     * @description Gets a single automation by ID for updating
     * @param automationId The ID of the automation to retrieve
     * @return Communication_Automation__c The automation record
     */
    @AuraEnabled
    public static Communication_Automation__c getSingleAutomation(String automationId) {
        try {
            System.debug('=== GETTING SINGLE AUTOMATION ===');
            System.debug('Automation ID: ' + automationId);

            if (String.isBlank(automationId)) {
                throw new AuraHandledException('Automation ID is required');
            }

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
                WHERE Id = :automationId
                LIMIT 1
            ];

            if (automations.isEmpty()) {
                System.debug('No automation found for ID: ' + automationId);
                return null;
            }

            Communication_Automation__c automation = automations[0];
            System.debug('Found automation: ' + automation.Name + ' - Is_Active__c: ' + automation.Is_Active__c);

            return automation;
        } catch (Exception e) {
            System.debug('Error retrieving single automation: ' + e.getMessage());
            System.debug('Exception: ' + e.getStackTraceString());
            throw new AuraHandledException('Error retrieving automation: ' + e.getMessage());
        }
    }

    /**
     * @description Starts an automation by setting it to active and scheduling it
     * @param automationId The ID of the automation to start
     * @return String Success message
     */
    @AuraEnabled
    public static String startAutomation(String automationId) {
        try {
            Communication_Automation__c automation = [
                SELECT Id, Name, Is_Active__c, Schedule_Frequency__c, Execution_Time__c
                FROM Communication_Automation__c
                WHERE Id = :automationId
                LIMIT 1
            ];

            if (automation.Is_Active__c) {
                throw new AuraHandledException('Automation is already active');
            }

            // Set automation to active first
            automation.Is_Active__c = true;
            update automation;

            // Schedule the automation if it's not on-demand
            if (automation.Schedule_Frequency__c != 'On Demand') {
                try {
                    String jobId = RI_CommAutomationScheduler.scheduleAutomation(automation);
                    if (String.isNotBlank(jobId)) {
                        System.debug(
                            'Successfully scheduled automation: ' + automation.Name + ' with job ID: ' + jobId
                        );
                        return 'Automation started and scheduled successfully';
                    } else {
                        System.debug('Failed to get job ID for automation: ' + automation.Name);
                        return 'Automation started but scheduling failed';
                    }
                } catch (Exception e) {
                    System.debug('Error scheduling automation: ' + e.getMessage());
                    return 'Automation started but scheduling failed: ' + e.getMessage();
                }
            } else {
                return 'Automation started successfully (On Demand - no scheduling required)';
            }
        } catch (Exception e) {
            System.debug('Error starting automation: ' + e.getMessage());
            System.debug('Exception: ' + e.getStackTraceString());
            throw new AuraHandledException('Error starting automation: ' + e.getMessage());
        }
    }

    /**
     * @description Stops an automation by setting it to inactive and removing its schedule
     * @param automationId The ID of the automation to stop
     * @return String Success message
     */
    @AuraEnabled
    public static String stopAutomation(String automationId) {
        try {
            Communication_Automation__c automation = [
                SELECT Id, Name, Is_Active__c, Schedule_Frequency__c
                FROM Communication_Automation__c
                WHERE Id = :automationId
                LIMIT 1
            ];

            if (!automation.Is_Active__c) {
                throw new AuraHandledException('Automation is already inactive');
            }

            // Always remove the schedule first, regardless of frequency
            try {
                RI_CommAutomationScheduler.removeAutomationSchedule(automationId);
                System.debug('Successfully removed schedule for automation: ' + automation.Name);
            } catch (Exception e) {
                System.debug('Error removing automation schedule: ' + e.getMessage());
                // Continue with stopping the automation even if schedule removal fails
            }

            // Set automation to inactive
            automation.Is_Active__c = false;
            update automation;

            return 'Automation stopped and removed from scheduler successfully';
        } catch (Exception e) {
            System.debug('Error stopping automation: ' + e.getMessage());
            System.debug('Exception: ' + e.getStackTraceString());
            throw new AuraHandledException('Error stopping automation: ' + e.getMessage());
        }
    }

    /**
     * @description Deletes an automation and all its related records
     * @param automationId The ID of the automation to delete
     * @return String Success message
     */
    @AuraEnabled
    public static String deleteAutomation(String automationId) {
        try {
            // First, stop the automation if it's active
            Communication_Automation__c automation = [
                SELECT Id, Name, Is_Active__c, Schedule_Frequency__c, Execution_Time__c
                FROM Communication_Automation__c
                WHERE Id = :automationId
                LIMIT 1
            ];

            // Remove the scheduled job if it exists
            String jobNamePattern = 'Communication Automation - % (' + automationId + ')';
            List<CronTrigger> cronTriggers = [
                SELECT Id, CronJobDetail.Name
                FROM CronTrigger
                WHERE CronJobDetail.Name LIKE :jobNamePattern AND State NOT IN ('DELETED', 'COMPLETE', 'ERROR')
            ];

            for (CronTrigger cronTrigger : cronTriggers) {
                System.abortJob(cronTrigger.Id);
            }

            // Delete the automation (this will cascade delete related records)
            delete automation;

            return 'Automation deleted successfully';
        } catch (Exception e) {
            System.debug('Error deleting automation: ' + e.getMessage());
            System.debug('Exception: ' + e.getStackTraceString());
            throw new AuraHandledException('Error deleting automation: ' + e.getMessage());
        }
    }

    /**
     * @description Gets record counts for all automations based on their where clauses
     * @return List<RecordCountWrapper> List of automation record counts
     */
    @AuraEnabled
    public static List<RecordCountWrapper> getAutomationRecordCounts() {
        try {
            List<RecordCountWrapper> automationCounts = new List<RecordCountWrapper>();

            // Get all active automations with their where clauses and agent/agency filters
            List<Communication_Automation__c> automations = [
                SELECT
                    Id,
                    Name,
                    Target_Object__c,
                    Where_Clause__c,
                    Is_Active__c,
                    Included_Agents__c,
                    Excluded_Agents__c,
                    Included_Agencies__c,
                    Excluded_Agencies__c
                FROM Communication_Automation__c
                WHERE Is_Active__c = TRUE
            ];

            for (Communication_Automation__c automation : automations) {
                try {
                    Integer recordCount = getRecordCountForAutomation(automation);
                    automationCounts.add(new RecordCountWrapper(automation.Id, recordCount));
                } catch (Exception e) {
                    System.debug('Error getting count for automation ' + automation.Name + ': ' + e.getMessage());
                    automationCounts.add(new RecordCountWrapper(automation.Id, -1)); // -1 indicates error
                }
            }

            return automationCounts;
        } catch (Exception e) {
            System.debug('Error getting automation record counts: ' + e.getMessage());
            throw new AuraHandledException('Error getting record counts: ' + e.getMessage());
        }
    }

    /**
     * @description Gets summary counts for automation dashboard
     * @return Map<String, Integer> Summary counts for active, inactive, daily, and today
     */
    @AuraEnabled
    public static Map<String, Integer> getAutomationSummaryCounts() {
        try {
            Map<String, Integer> summaryCounts = new Map<String, Integer>();

            // Get all automations
            List<Communication_Automation__c> automations = [
                SELECT Id, Is_Active__c, Schedule_Frequency__c, Execution_Time__c, Next_Execution_Time__c
                FROM Communication_Automation__c
            ];

            Integer activeCount = 0;
            Integer inactiveCount = 0;
            Integer dailyCount = 0;
            Integer todayCount = 0;

            Date today = Date.today();

            for (Communication_Automation__c automation : automations) {
                if (automation.Is_Active__c == true) {
                    activeCount++;
                } else {
                    inactiveCount++;
                }

                if (automation.Schedule_Frequency__c == 'Daily') {
                    dailyCount++;
                }

                // Check if automation is triggering today based on Next_Execution_Time__c
                if (automation.Is_Active__c == true && automation.Next_Execution_Time__c != null) {
                    Date nextExecutionDate = automation.Next_Execution_Time__c.date();
                    if (nextExecutionDate == today) {
                        todayCount++;
                    }
                }
            }

            summaryCounts.put('active', activeCount);
            summaryCounts.put('inactive', inactiveCount);
            summaryCounts.put('daily', dailyCount);
            summaryCounts.put('today', todayCount);

            return summaryCounts;
        } catch (Exception e) {
            System.debug('Error getting automation summary counts: ' + e.getMessage());
            throw new AuraHandledException('Error getting summary counts: ' + e.getMessage());
        }
    }

    /**
     * @description Test method to verify agent/agency filter logic
     * @param automationId The automation ID to test
     * @return String Debug information about the filter
     */
    @AuraEnabled
    public static String testAgentAgencyFilter(String automationId) {
        try {
            Communication_Automation__c automation = [
                SELECT
                    Id,
                    Name,
                    Target_Object__c,
                    Where_Clause__c,
                    Is_Active__c,
                    Included_Agents__c,
                    Excluded_Agents__c,
                    Included_Agencies__c,
                    Excluded_Agencies__c
                FROM Communication_Automation__c
                WHERE Id = :automationId
            ];

            String agentAgencyFilter = buildAgentAgencyFilterForCount(automation);
            Integer recordCount = getRecordCountForAutomation(automation);

            return 'Automation: ' +
                automation.Name +
                '\nIncluded Agents: ' +
                automation.Included_Agents__c +
                '\nExcluded Agents: ' +
                automation.Excluded_Agents__c +
                '\nIncluded Agencies: ' +
                automation.Included_Agencies__c +
                '\nExcluded Agencies: ' +
                automation.Excluded_Agencies__c +
                '\nAgent/Agency Filter: ' +
                agentAgencyFilter +
                '\nRecord Count: ' +
                recordCount;
        } catch (Exception e) {
            return 'Error: ' + e.getMessage();
        }
    }

    /**
     * @description Wrapper class for automation record counts
     */
    public class RecordCountWrapper {
        @AuraEnabled
        public String automationId;
        @AuraEnabled
        public Integer recordCount;

        public RecordCountWrapper(String automationId, Integer recordCount) {
            this.automationId = automationId;
            this.recordCount = recordCount;
        }
    }

    /**
     * @description Gets skipped automation records for a specific automation
     * @param automationId The ID of the communication automation
     * @param startDate Start date for filtering (optional)
     * @param endDate End date for filtering (optional)
     * @return List<SkippedAutomationWrapper> List of skipped automation records
     */
    @AuraEnabled
    public static List<SkippedAutomationWrapper> getSkippedAutomationRecords(
        String automationId,
        String startDateStr,
        String endDateStr
    ) {
        try {
            Date startDate = null;
            Date endDate = null;

            if (String.isNotBlank(startDateStr)) {
                startDate = Date.valueOf(startDateStr);
            }

            if (String.isNotBlank(endDateStr)) {
                endDate = Date.valueOf(endDateStr);
            }

            List<Skipped_Automation__c> skippedRecords = RI_SkippedAutomationHandler.getSkippedAutomations(
                automationId,
                startDate,
                endDate
            );

            List<SkippedAutomationWrapper> wrappers = new List<SkippedAutomationWrapper>();
            for (Skipped_Automation__c record : skippedRecords) {
                wrappers.add(new SkippedAutomationWrapper(record));
            }

            return wrappers;
        } catch (Exception e) {
            System.debug('Error getting skipped automation records: ' + e.getMessage());
            throw new AuraHandledException('Error getting skipped automation records: ' + e.getMessage());
        }
    }

    /**
     * @description Wrapper class for skipped automation records
     */
    public class SkippedAutomationWrapper {
        @AuraEnabled
        public String id;
        @AuraEnabled
        public String name;
        @AuraEnabled
        public String targetRecordId;
        @AuraEnabled
        public String targetRecordType;
        @AuraEnabled
        public Date skippedDate;
        @AuraEnabled
        public DateTime createdDate;
        @AuraEnabled
        public String recordUrl;

        public SkippedAutomationWrapper(Skipped_Automation__c record) {
            this.id = record.Id;
            this.name = record.Name;
            this.targetRecordId = record.Target_Record_ID__c;
            this.targetRecordType = record.Target_Record_Type__c;
            this.skippedDate = record.Skipped_Date__c;
            this.createdDate = record.CreatedDate;
            this.recordUrl =
                '/lightning/r/' +
                record.Target_Record_Type__c +
                '/' +
                record.Target_Record_ID__c +
                '/view';
        }
    }

    /**
     * @description Wrapper for listing records that will be triggered by an automation
     */
    public class AutomationListRecord {
        @AuraEnabled
        public String id;
        @AuraEnabled
        public String name;
        @AuraEnabled
        public String url;
        @AuraEnabled
        public String objectApiName;

        public AutomationListRecord(String id, String name, String url, String objectApiName) {
            this.id = id;
            this.name = name;
            this.url = url;
            this.objectApiName = objectApiName;
        }
    }

    /**
     * @description Returns up to maxRecords records for the given automation using its target object and where clause
     * @param automationId The automation ID
     * @param maxRecords Optional max number of records to return (defaults to 200)
     */
    @AuraEnabled
    public static List<AutomationListRecord> getAutomationRecords(String automationId, Integer maxRecords) {
        try {
            if (String.isBlank(automationId)) {
                throw new AuraHandledException('Automation ID is required.');
            }

            Integer limitSize = (maxRecords == null || maxRecords <= 0 || maxRecords > 1000) ? 200 : maxRecords;

            Communication_Automation__c automation = [
                SELECT
                    Id,
                    Name,
                    Target_Object__c,
                    Where_Clause__c,
                    Included_Agents__c,
                    Excluded_Agents__c,
                    Included_Agencies__c,
                    Excluded_Agencies__c
                FROM Communication_Automation__c
                WHERE Id = :automationId
                LIMIT 1
            ];

            String targetObject = automation.Target_Object__c;
            String whereClause = automation.Where_Clause__c;

            if (String.isBlank(targetObject)) {
                return new List<AutomationListRecord>();
            }

            // Build field list dynamically based on object schema
            Schema.SObjectType sObjectType = Schema.getGlobalDescribe().get(targetObject);
            if (sObjectType == null) {
                throw new AuraHandledException('Unknown target object: ' + targetObject);
            }
            Schema.DescribeSObjectResult describe = sObjectType.getDescribe();
            Map<String, Schema.SObjectField> fieldsMap = describe.fields.getMap();

            Boolean hasName = fieldsMap.containsKey('Name');
            Boolean hasSubject = fieldsMap.containsKey('Subject');

            // Always select Id; add the most appropriate name field
            List<String> fieldTokens = new List<String>{ 'Id' };
            if (hasName) {
                fieldTokens.add('Name');
            } else if (hasSubject) {
                fieldTokens.add('Subject');
            }

            String selectFields = String.join(fieldTokens, ', ');

            // Process dynamic date tokens in the where clause
            if (String.isNotBlank(whereClause)) {
                whereClause = processDynamicDates(whereClause);
            }

            // Build agent and agency filter
            String agentAgencyFilter = buildAgentAgencyFilterForCount(automation);

            String soql = 'SELECT ' + selectFields + ' FROM ' + targetObject;

            List<String> conditions = new List<String>();

            // Add the main where clause if it exists
            if (String.isNotBlank(whereClause)) {
                conditions.add('(' + whereClause + ')');
            }

            // Add agent and agency filter if it exists
            if (String.isNotBlank(agentAgencyFilter)) {
                conditions.add('(' + agentAgencyFilter + ')');
            }

            // Combine all conditions
            if (!conditions.isEmpty()) {
                soql += ' WHERE ' + String.join(conditions, ' AND ');
            }

            soql += ' LIMIT ' + String.valueOf(limitSize);

            List<SObject> results = Database.query(soql);

            // Filter out records that should be skipped based on Skipped_Automation__c records
            Date currentExecutionDate = Date.today();
            List<SObject> filteredResults = RI_SkippedAutomationHandler.filterAlreadySkippedRecords(
                automationId,
                results,
                currentExecutionDate
            );

            System.debug(
                'getAutomationRecords - Original records: ' +
                    results.size() +
                    ', After filtering skipped records: ' +
                    filteredResults.size()
            );

            List<AutomationListRecord> records = new List<AutomationListRecord>();
            for (SObject row : filteredResults) {
                String recId = (String) row.get('Id');
                String displayName = null;
                if (hasName) {
                    displayName = (String) row.get('Name');
                } else if (hasSubject) {
                    displayName = (String) row.get('Subject');
                }
                if (String.isBlank(displayName)) {
                    displayName = recId;
                }
                // Lightning record view URL
                String url = '/lightning/r/' + targetObject + '/' + recId + '/view';
                records.add(new AutomationListRecord(recId, displayName, url, targetObject));
            }

            return records;
        } catch (Exception e) {
            System.debug('Error getting automation records: ' + e.getMessage());
            System.debug('Exception: ' + e.getStackTraceString());
            throw new AuraHandledException('Error getting automation records: ' + e.getMessage());
        }
    }

    /**
     * @description Gets the record count for a specific automation based on its where clause
     * @param automation The automation record
     * @return Integer The number of records that match the automation criteria
     */
    private static Integer getRecordCountForAutomation(Communication_Automation__c automation) {
        try {
            System.debug('=== getRecordCountForAutomation called for: ' + automation.Name + ' ===');

            String targetObject = automation.Target_Object__c;
            String whereClause = automation.Where_Clause__c;

            System.debug('Target Object: ' + targetObject);
            System.debug('Original Where Clause: ' + whereClause);

            // Process dynamic date replacements
            whereClause = processDynamicDates(whereClause);
            System.debug('Processed Where Clause: ' + whereClause);

            // Build agent and agency filter
            String agentAgencyFilter = buildAgentAgencyFilterForCount(automation);

            // Build the count query
            String countQuery = 'SELECT COUNT() FROM ' + targetObject;

            List<String> conditions = new List<String>();

            // Add the main where clause if it exists
            if (String.isNotBlank(whereClause)) {
                conditions.add('(' + whereClause + ')');
                System.debug('Added main where clause: ' + whereClause);
            }

            // Add agent and agency filter if it exists
            if (String.isNotBlank(agentAgencyFilter)) {
                conditions.add('(' + agentAgencyFilter + ')');
                System.debug('Added agent/agency filter: ' + agentAgencyFilter);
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

    /**
     * @description Builds agent and agency filter for record count queries
     * @param automation The automation record with agent/agency filter fields
     * @return String The agent and agency filter condition
     */
    private static String buildAgentAgencyFilterForCount(Communication_Automation__c automation) {
        List<String> conditions = new List<String>();

        System.debug('Building agent/agency filter for automation: ' + automation.Name);
        System.debug('Included_Agents__c: ' + automation.Included_Agents__c);
        System.debug('Excluded_Agents__c: ' + automation.Excluded_Agents__c);
        System.debug('Included_Agencies__c: ' + automation.Included_Agencies__c);
        System.debug('Excluded_Agencies__c: ' + automation.Excluded_Agencies__c);

        // Handle included agents (already formatted with quotes from JS)
        if (String.isNotBlank(automation.Included_Agents__c)) {
            conditions.add('VRNA__Primary_Producer__c IN (' + automation.Included_Agents__c + ')');
        }

        // Handle excluded agents (already formatted with quotes from JS)
        if (String.isNotBlank(automation.Excluded_Agents__c)) {
            conditions.add('VRNA__Primary_Producer__c NOT IN (' + automation.Excluded_Agents__c + ')');
        }

        // Handle included agencies (already formatted with quotes from JS)
        if (String.isNotBlank(automation.Included_Agencies__c)) {
            conditions.add('VRNA__Agency__c IN (' + automation.Included_Agencies__c + ')');
        }

        // Handle excluded agencies (already formatted with quotes from JS)
        if (String.isNotBlank(automation.Excluded_Agencies__c)) {
            conditions.add('VRNA__Agency__c NOT IN (' + automation.Excluded_Agencies__c + ')');
        }

        String result = String.join(conditions, ' AND ');
        System.debug('Generated agent/agency filter: ' + result);
        return result;
    }

    /**
     * @description Processes dynamic date expressions in where clauses
     * @param whereClause The original where clause
     * @return String The processed where clause with dynamic dates
     */
    public static String processDynamicDates(String whereClause) {
        if (String.isBlank(whereClause)) {
            return whereClause;
        }

        // Replace TODAY_PLUS_N with actual date calculations (new format)
        if (whereClause.contains('TODAY_PLUS_')) {
            String[] parts = whereClause.split('TODAY_PLUS_');
            for (Integer i = 1; i < parts.size(); i++) {
                String part = parts[i];
                // Find the number after TODAY_PLUS_
                String numberStr = '';
                for (Integer j = 0; j < part.length(); j++) {
                    if (part.substring(j, j + 1).isNumeric()) {
                        numberStr += part.substring(j, j + 1);
                    } else {
                        break;
                    }
                }

                if (String.isNotBlank(numberStr)) {
                    Integer days = Integer.valueOf(numberStr);
                    Date calculatedDate = Date.today().addDays(days);
                    String dateString = formatDateForSOQL(calculatedDate);
                    whereClause = whereClause.replace('TODAY_PLUS_' + numberStr, dateString);
                }
            }
        }

        // Replace TODAY + N with actual date calculations (old format)
        if (whereClause.contains('TODAY +')) {
            String[] parts = whereClause.split('TODAY \\+');
            for (Integer i = 1; i < parts.size(); i++) {
                String part = parts[i];
                // Find the number after TODAY +
                String numberStr = '';
                for (Integer j = 0; j < part.length(); j++) {
                    if (part.substring(j, j + 1).isNumeric()) {
                        numberStr += part.substring(j, j + 1);
                    } else {
                        break;
                    }
                }

                if (String.isNotBlank(numberStr)) {
                    Integer days = Integer.valueOf(numberStr);
                    Date calculatedDate = Date.today().addDays(days);
                    String dateString = formatDateForSOQL(calculatedDate);
                    whereClause = whereClause.replace('TODAY +' + numberStr, dateString);
                }
            }
        }

        return whereClause;
    }

    /**
     * @description Formats a Date object for SOQL queries (YYYY-MM-DD format)
     * @param dateToFormat The date to format
     * @return String The formatted date string
     */
    private static String formatDateForSOQL(Date dateToFormat) {
        if (dateToFormat == null) {
            return '';
        }

        // Format as YYYY-MM-DD for SOQL compatibility
        String year = String.valueOf(dateToFormat.year());
        String month = String.valueOf(dateToFormat.month()).leftPad(2, '0');
        String day = String.valueOf(dateToFormat.day()).leftPad(2, '0');

        return year + '-' + month + '-' + day;
    }

    /**
     * @description Result wrapper for validating a where condition
     */
    public class ConditionValidationResult {
        @AuraEnabled
        public Boolean success;
        @AuraEnabled
        public String message;
        @AuraEnabled
        public Integer recordCount;

        public ConditionValidationResult(Boolean success, String message, Integer recordCount) {
            this.success = success;
            this.message = message;
            this.recordCount = recordCount;
        }
    }

    /**
     * @description Validates a condition (where clause) against a target object and returns record count
     * @param targetObject API name of the SObject (e.g., Account)
     * @param whereClause The condition to validate (without the WHERE keyword)
     * @param includedAgents Comma-separated list of included agents
     * @param excludedAgents Comma-separated list of excluded agents
     * @param includedAgencies Comma-separated list of included agencies
     * @param excludedAgencies Comma-separated list of excluded agencies
     */
    @AuraEnabled
    public static ConditionValidationResult validateCondition(
        String targetObject,
        String whereClause,
        String includedAgents,
        String excludedAgents,
        String includedAgencies,
        String excludedAgencies
    ) {
        try {
            if (String.isBlank(targetObject)) {
                return new ConditionValidationResult(false, 'Please select a Target Object first.', null);
            }

            // Validate object exists
            Schema.SObjectType sObjectType = Schema.getGlobalDescribe().get(targetObject);
            if (sObjectType == null) {
                return new ConditionValidationResult(false, 'Unknown target object: ' + targetObject, null);
            }

            // Process dynamic date expressions
            if (String.isNotBlank(whereClause)) {
                whereClause = processDynamicDates(whereClause);
            }

            String countQuery = 'SELECT COUNT() FROM ' + targetObject;
            List<String> whereConditions = new List<String>();

            // Add the original where clause if provided
            if (String.isNotBlank(whereClause)) {
                whereConditions.add('(' + whereClause + ')');
            }

            // Add agent and agency filtering for Policy objects
            if (targetObject == 'VRNA__Policy__c') {
                String agentAgencyFilter = buildAgentAgencyFilterForValidation(
                    includedAgents,
                    excludedAgents,
                    includedAgencies,
                    excludedAgencies
                );
                if (String.isNotBlank(agentAgencyFilter)) {
                    whereConditions.add('(' + agentAgencyFilter + ')');
                }
            }

            // Combine all conditions
            if (!whereConditions.isEmpty()) {
                countQuery += ' WHERE ' + String.join(whereConditions, ' AND ');
            }

            Integer recordCount = Database.countQuery(countQuery);
            return new ConditionValidationResult(true, 'Condition is valid.', recordCount);
        } catch (Exception e) {
            return new ConditionValidationResult(false, 'Invalid condition: ' + e.getMessage(), null);
        }
    }

    /**
     * @description Builds the agent and agency filtering conditions for validation
     * @param includedAgents Comma-separated list of included agents (already formatted with quotes)
     * @param excludedAgents Comma-separated list of excluded agents (already formatted with quotes)
     * @param includedAgencies Comma-separated list of included agencies (already formatted with quotes)
     * @param excludedAgencies Comma-separated list of excluded agencies (already formatted with quotes)
     * @return String The SOQL filter conditions for agents and agencies
     */
    private static String buildAgentAgencyFilterForValidation(
        String includedAgents,
        String excludedAgents,
        String includedAgencies,
        String excludedAgencies
    ) {
        List<String> conditions = new List<String>();

        // Handle included agents (already formatted with quotes from JS)
        if (String.isNotBlank(includedAgents)) {
            conditions.add('VRNA__Primary_Producer__c IN (' + includedAgents + ')');
        }

        // Handle excluded agents (already formatted with quotes from JS)
        if (String.isNotBlank(excludedAgents)) {
            conditions.add('VRNA__Primary_Producer__c NOT IN (' + excludedAgents + ')');
        }

        // Handle included agencies (already formatted with quotes from JS)
        if (String.isNotBlank(includedAgencies)) {
            conditions.add('VRNA__Agency__c IN (' + includedAgencies + ')');
        }

        // Handle excluded agencies (already formatted with quotes from JS)
        if (String.isNotBlank(excludedAgencies)) {
            conditions.add('VRNA__Agency__c NOT IN (' + excludedAgencies + ')');
        }

        return String.join(conditions, ' AND ');
    }

    /**
     * @description Returns a curated list of fields for Policy object for building conditions
     */
    @AuraEnabled(cacheable=true)
    public static List<Map<String, Object>> getPolicyFieldOptions() {
        List<Map<String, Object>> results = new List<Map<String, Object>>();
        try {
            Schema.SObjectType sObjType = Schema.getGlobalDescribe().get('VRNA__Policy__c');
            if (sObjType == null) {
                return results;
            }
            Schema.DescribeSObjectResult d = sObjType.getDescribe();
            Map<String, Schema.SObjectField> fields = d.fields.getMap();

            // Only allow specific fields for condition builder
            List<String> fieldNames = new List<String>{
                'VRNA__Status__c',
                'VRNA__House__c',
                'CCV_Policy__c',
                'VRNA__Effective_Date__c',
                'VRNA__Expiration_Date__c',
                'VRNA__Primary_Producer__c',
                'VRNA__AM__c',
                'VRNA__Policy_Type__c',
                'VRNA__Department__c',
                'VRNA__Branch__c',
                'RecordTypeId',
                'VRNA__Policy_Issuing_State_picklist__c',
                'VRNA__Cancellation_Date__c',
                'VRNA__Account__c',
                'Account_Tier__c',
                'VRNA__Target_Premium__c',
                'VRNA__Initial_Premium_Amount__c'
            };

            // Allowed types for condition builder
            Set<Schema.DisplayType> allowed = new Set<Schema.DisplayType>{
                Schema.DisplayType.String,
                Schema.DisplayType.TextArea,
                Schema.DisplayType.Email,
                Schema.DisplayType.Phone,
                Schema.DisplayType.Picklist,
                Schema.DisplayType.MultiPicklist,
                Schema.DisplayType.Id,
                Schema.DisplayType.Reference,
                Schema.DisplayType.Currency,
                Schema.DisplayType.Double,
                Schema.DisplayType.Integer,
                Schema.DisplayType.Percent,
                Schema.DisplayType.Date,
                Schema.DisplayType.Datetime,
                Schema.DisplayType.Boolean
            };

            // Create a list to sort by label
            List<Map<String, Object>> fieldList = new List<Map<String, Object>>();

            // Loop through allowed fields instead of all schema fields
            for (String fieldName : fieldNames) {
                // Check if the field exists in the schema
                if (!fields.containsKey(fieldName)) {
                    continue;
                }

                Schema.DescribeFieldResult fd = fields.get(fieldName).getDescribe();

                // Check if the field type is allowed
                if (!allowed.contains(fd.getType())) {
                    continue;
                }

                String typeLabel = 'String';
                String inputType = 'text';
                List<Map<String, String>> picklistValues = new List<Map<String, String>>();

                Schema.DisplayType dt = fd.getType();
                if (dt == Schema.DisplayType.Boolean) {
                    typeLabel = 'Boolean';
                    inputType = 'checkbox';
                    picklistValues.add(new Map<String, String>{ 'label' => 'True', 'value' => 'true' });
                    picklistValues.add(new Map<String, String>{ 'label' => 'False', 'value' => 'false' });
                } else if (dt == Schema.DisplayType.Date) {
                    typeLabel = 'Date';
                    inputType = 'date';
                } else if (dt == Schema.DisplayType.Datetime) {
                    typeLabel = 'DateTime';
                    inputType = 'datetime-local';
                } else if (dt == Schema.DisplayType.Currency) {
                    typeLabel = 'Currency';
                    inputType = 'number';
                } else if (
                    dt == Schema.DisplayType.Double ||
                    dt == Schema.DisplayType.Integer ||
                    dt == Schema.DisplayType.Percent
                ) {
                    typeLabel = 'Number';
                    inputType = 'number';
                } else if (dt == Schema.DisplayType.Picklist || dt == Schema.DisplayType.MultiPicklist) {
                    typeLabel = 'Picklist';
                    inputType = 'picklist';
                    // Get picklist values
                    List<Schema.PicklistEntry> entries = fd.getPicklistValues();
                    for (Schema.PicklistEntry entry : entries) {
                        if (entry.isActive()) {
                            picklistValues.add(
                                new Map<String, String>{ 'label' => entry.getLabel(), 'value' => entry.getValue() }
                            );
                        }
                    }
                } else if (fieldName == 'RecordTypeId') {
                    typeLabel = 'Record Type';
                    inputType = 'picklist';
                    // Get record type values for VRNA__Policy__c
                    List<RecordType> recordTypes = [
                        SELECT Id, Name, DeveloperName
                        FROM RecordType
                        WHERE SObjectType = 'VRNA__Policy__c' AND IsActive = TRUE
                        ORDER BY Name
                    ];
                    for (RecordType rt : recordTypes) {
                        picklistValues.add(new Map<String, String>{ 'label' => rt.Name, 'value' => rt.Id });
                    }
                }

                Map<String, Object> fieldInfo = new Map<String, Object>{
                    'label' => fd.getLabel(),
                    'value' => fieldName,
                    'dataType' => typeLabel,
                    'inputType' => inputType,
                    'picklistValues' => picklistValues
                };

                fieldList.add(fieldInfo);
            }

            // Sort by label alphabetically
            fieldList.sort(new FieldLabelComparator());
            results.addAll(fieldList);
            return results;
        } catch (Exception e) {
            return results;
        }
    }

    /**
     * @description Returns a list of agents for selection
     */
    @AuraEnabled(cacheable=true)
    public static List<Map<String, String>> getAgentOptions() {
        List<Map<String, String>> results = new List<Map<String, String>>();
        try {
            // Query for unique agent names from Policy records
            List<AggregateResult> agents = [
                SELECT VRNA__Primary_Producer__c
                FROM VRNA__Policy__c
                WHERE VRNA__Primary_Producer__c != NULL
                GROUP BY VRNA__Primary_Producer__c
                ORDER BY VRNA__Primary_Producer__c
            ];

            for (AggregateResult agent : agents) {
                String agentName = (String) agent.get('VRNA__Primary_Producer__c');
                results.add(new Map<String, String>{ 'label' => agentName, 'value' => agentName });
            }
        } catch (Exception e) {
            System.debug('Error getting agent options: ' + e.getMessage());
        }
        return results;
    }

    /**
     * @description Returns a list of agencies for selection
     */
    @AuraEnabled(cacheable=true)
    public static List<Map<String, String>> getAgencyOptions() {
        List<Map<String, String>> results = new List<Map<String, String>>();
        try {
            // Query for unique agency names from Policy records
            List<AggregateResult> agencies = [
                SELECT VRNA__Agency__c
                FROM VRNA__Policy__c
                WHERE VRNA__Agency__c != NULL
                GROUP BY VRNA__Agency__c
                ORDER BY VRNA__Agency__c
            ];

            for (AggregateResult agency : agencies) {
                String agencyName = (String) agency.get('VRNA__Agency__c');
                results.add(new Map<String, String>{ 'label' => agencyName, 'value' => agencyName });
            }
        } catch (Exception e) {
            System.debug('Error getting agency options: ' + e.getMessage());
        }
        return results;
    }

    /**
     * @description Comparator class to sort fields by label alphabetically
     */
    public class FieldLabelComparator implements Comparator<Map<String, Object>> {
        public Integer compare(Map<String, Object> field1, Map<String, Object> field2) {
            String label1 = (String) field1.get('label');
            String label2 = (String) field2.get('label');
            if (label1 == null)
                label1 = '';
            if (label2 == null)
                label2 = '';
            return label1.compareTo(label2);
        }
    }

    /**
     * @description Gets email template preview data
     * @param templateId The ID of the email template
     * @return Map<String, Object> Template preview data
     */
    @AuraEnabled
    public static Map<String, Object> getEmailTemplatePreview(String templateId) {
        try {
            if (String.isBlank(templateId)) {
                throw new AuraHandledException('Template ID is required.');
            }

            List<EmailTemplate> templates = [
                SELECT Id, Name, Subject, Body, HtmlValue, TemplateType
                FROM EmailTemplate
                WHERE Id = :templateId AND IsActive = TRUE
                LIMIT 1
            ];

            if (templates.isEmpty()) {
                throw new AuraHandledException('Template not found or inactive.');
            }

            EmailTemplate template = templates[0];

            Map<String, Object> result = new Map<String, Object>{
                'name' => template.Name,
                'subject' => template.Subject,
                'body' => String.isNotBlank(template.HtmlValue) ? template.HtmlValue : template.Body,
                'templateType' => template.TemplateType
            };

            return result;
        } catch (Exception e) {
            System.debug('Error getting email template preview: ' + e.getMessage());
            throw new AuraHandledException('Error getting email template preview: ' + e.getMessage());
        }
    }

    /**
     * @description Checks if an automation with the same condition and communication types already exists
     * @param targetObject The target object for the automation
     * @param whereClause The condition to check for duplicates
     * @param lifecycleStage The lifecycle stage (optional, for additional filtering)
     * @param enableEmail Whether email communication is enabled
     * @param enableSMS Whether SMS communication is enabled
     * @param enableTask Whether task communication is enabled
     * @return Map<String, Object> Contains duplicate info and existing automation details
     */
    @AuraEnabled
    public static Map<String, Object> checkDuplicateAutomation(
        String targetObject,
        String whereClause,
        String lifecycleStage,
        Boolean enableEmail,
        Boolean enableSMS,
        Boolean enableTask,
        String excludeAutomationId,
        String includedAgents,
        String excludedAgents,
        String includedAgencies,
        String excludedAgencies
    ) {
        try {
            System.debug('=== CHECKING FOR DUPLICATE AUTOMATION ===');
            System.debug('Target Object: ' + targetObject);
            System.debug('Where Clause: ' + whereClause);
            System.debug('Lifecycle Stage: ' + lifecycleStage);
            System.debug('Enable Email: ' + enableEmail);
            System.debug('Enable SMS: ' + enableSMS);
            System.debug('Enable Task: ' + enableTask);
            System.debug('Included Agents: ' + includedAgents);
            System.debug('Excluded Agents: ' + excludedAgents);
            System.debug('Included Agencies: ' + includedAgencies);
            System.debug('Excluded Agencies: ' + excludedAgencies);

            if (String.isBlank(targetObject) || String.isBlank(whereClause)) {
                throw new AuraHandledException('Target Object and Where Clause are required for duplicate checking');
            }

            // Normalize the where clause for comparison
            String normalizedWhereClause = normalizeWhereClause(whereClause);
            System.debug('Normalized Where Clause: ' + normalizedWhereClause);

            // Build the query to find existing automations with their communication types and agent/agency filters
            String query =
                'SELECT Id, Name, Target_Object__c, Lifecycle_Stage__c, Where_Clause__c, Is_Active__c, CreatedDate, ' +
                'Included_Agents__c, Excluded_Agents__c, Included_Agencies__c, Excluded_Agencies__c, ' +
                '(SELECT Id FROM Email_Automations__r), ' +
                '(SELECT Id FROM SMS_Automations__r), ' +
                '(SELECT Id FROM Task_Automations__r) ' +
                'FROM Communication_Automation__c ' +
                'WHERE Target_Object__c = :targetObject';

            // Add lifecycle stage filter if provided
            if (String.isNotBlank(lifecycleStage)) {
                query += ' AND Lifecycle_Stage__c = :lifecycleStage';
            }

            // Exclude the current automation being edited
            if (String.isNotBlank(excludeAutomationId)) {
                query += ' AND Id != :excludeAutomationId';
                System.debug('Excluding automation ID: ' + excludeAutomationId);
            }

            query += ' ORDER BY CreatedDate DESC';

            List<Communication_Automation__c> existingAutomations = Database.query(query);
            System.debug('Found ' + existingAutomations.size() + ' existing automations to check');

            List<Map<String, Object>> duplicates = new List<Map<String, Object>>();

            for (Communication_Automation__c automation : existingAutomations) {
                if (String.isNotBlank(automation.Where_Clause__c)) {
                    String existingNormalized = normalizeWhereClause(automation.Where_Clause__c);
                    System.debug('Comparing with existing: ' + existingNormalized);

                    if (existingNormalized.equalsIgnoreCase(normalizedWhereClause)) {
                        // Check if communication types match
                        Boolean hasEmail = !automation.Email_Automations__r.isEmpty();
                        Boolean hasSMS = !automation.SMS_Automations__r.isEmpty();
                        Boolean hasTask = !automation.Task_Automations__r.isEmpty();

                        // Check if agent and agency filters match
                        Boolean agentsMatch = compareAgentAgencyFilters(
                            automation.Included_Agents__c,
                            automation.Excluded_Agents__c,
                            automation.Included_Agencies__c,
                            automation.Excluded_Agencies__c,
                            includedAgents,
                            excludedAgents,
                            includedAgencies,
                            excludedAgencies
                        );

                        // Only consider it a duplicate if ALL communication types AND agent/agency filters match
                        Boolean isDuplicate =
                            (hasEmail == enableEmail) &&
                            (hasSMS == enableSMS) &&
                            (hasTask == enableTask) &&
                            agentsMatch;

                        if (isDuplicate) {
                            Map<String, Object> duplicateInfo = new Map<String, Object>();
                            duplicateInfo.put('id', automation.Id);
                            duplicateInfo.put('name', automation.Name);
                            duplicateInfo.put('lifecycleStage', automation.Lifecycle_Stage__c);
                            duplicateInfo.put('isActive', automation.Is_Active__c);
                            duplicateInfo.put('createdDate', automation.CreatedDate);
                            duplicateInfo.put('whereClause', automation.Where_Clause__c);
                            duplicateInfo.put('hasEmail', hasEmail);
                            duplicateInfo.put('hasSMS', hasSMS);
                            duplicateInfo.put('hasTask', hasTask);
                            duplicates.add(duplicateInfo);
                        }
                    }
                }
            }

            Map<String, Object> result = new Map<String, Object>();
            result.put('hasDuplicates', !duplicates.isEmpty());
            result.put('duplicates', duplicates);
            result.put('duplicateCount', duplicates.size());

            System.debug('Duplicate check result: ' + result);
            return result;
        } catch (Exception e) {
            System.debug('Error checking for duplicate automation: ' + e.getMessage());
            System.debug('Exception: ' + e.getStackTraceString());
            throw new AuraHandledException('Error checking for duplicate automation: ' + e.getMessage());
        }
    }

    /**
     * @description Gets the name of a record by its ID
     * @param recordId The ID of the record
     * @param targetObject The target object type
     * @return String The name of the record
     */
    @AuraEnabled
    public static String getRecordName(String recordId, String targetObject) {
        try {
            if (String.isBlank(recordId) || String.isBlank(targetObject)) {
                System.debug('getRecordName: recordId or targetObject is blank');
                return '';
            }

            System.debug('getRecordName: Getting name for recordId: ' + recordId + ', targetObject: ' + targetObject);

            // Special handling for User object
            if (targetObject == 'User') {
                String query = 'SELECT Id, Name, FirstName, LastName, Username FROM User WHERE Id = :recordId LIMIT 1';
                List<User> users = Database.query(query);

                if (!users.isEmpty()) {
                    User user = users[0];
                    String userName = '';

                    // Try to get the full name
                    if (String.isNotBlank(user.Name)) {
                        userName = user.Name;
                    } else if (String.isNotBlank(user.FirstName) || String.isNotBlank(user.LastName)) {
                        // Construct name from first and last name
                        userName =
                            (user.FirstName != null ? user.FirstName : '') +
                            ' ' +
                            (user.LastName != null ? user.LastName : '');
                        userName = userName.trim();
                    } else if (String.isNotBlank(user.Username)) {
                        // Fallback to username
                        userName = user.Username;
                    }

                    System.debug('getRecordName: User name resolved to: ' + userName);
                    return userName;
                }
            } else {
                // Generic handling for other objects
                String query = 'SELECT Name FROM ' + targetObject + ' WHERE Id = :recordId LIMIT 1';
                List<SObject> records = Database.query(query);

                if (!records.isEmpty()) {
                    String name = (String) records[0].get('Name');
                    System.debug('getRecordName: Generic name resolved to: ' + name);
                    return name;
                }
            }

            System.debug('getRecordName: No record found for ID: ' + recordId);
            return '';
        } catch (Exception e) {
            System.debug('Error getting record name: ' + e.getMessage());
            System.debug('Stack trace: ' + e.getStackTraceString());
            return '';
        }
    }

    /**
     * @description Compares agent and agency filters for duplicate checking
     * @param existingIncludedAgents The existing included agents
     * @param existingExcludedAgents The existing excluded agents
     * @param existingIncludedAgencies The existing included agencies
     * @param existingExcludedAgencies The existing excluded agencies
     * @param newIncludedAgents The new included agents
     * @param newExcludedAgents The new excluded agents
     * @param newIncludedAgencies The new included agencies
     * @param newExcludedAgencies The new excluded agencies
     * @return Boolean True if the filters match, false otherwise
     */
    private static Boolean compareAgentAgencyFilters(
        String existingIncludedAgents,
        String existingExcludedAgents,
        String existingIncludedAgencies,
        String existingExcludedAgencies,
        String newIncludedAgents,
        String newExcludedAgents,
        String newIncludedAgencies,
        String newExcludedAgencies
    ) {
        try {
            // Normalize the agent and agency strings for comparison
            String normalizedExistingIncludedAgents = normalizeAgentAgencyString(existingIncludedAgents);
            String normalizedExistingExcludedAgents = normalizeAgentAgencyString(existingExcludedAgents);
            String normalizedExistingIncludedAgencies = normalizeAgentAgencyString(existingIncludedAgencies);
            String normalizedExistingExcludedAgencies = normalizeAgentAgencyString(existingExcludedAgencies);

            String normalizedNewIncludedAgents = normalizeAgentAgencyString(newIncludedAgents);
            String normalizedNewExcludedAgents = normalizeAgentAgencyString(newExcludedAgents);
            String normalizedNewIncludedAgencies = normalizeAgentAgencyString(newIncludedAgencies);
            String normalizedNewExcludedAgencies = normalizeAgentAgencyString(newExcludedAgencies);

            // Compare all filters
            Boolean agentsMatch =
                normalizedExistingIncludedAgents.equalsIgnoreCase(normalizedNewIncludedAgents) &&
                normalizedExistingExcludedAgents.equalsIgnoreCase(normalizedNewExcludedAgents);

            Boolean agenciesMatch =
                normalizedExistingIncludedAgencies.equalsIgnoreCase(normalizedNewIncludedAgencies) &&
                normalizedExistingExcludedAgencies.equalsIgnoreCase(normalizedNewExcludedAgencies);

            System.debug(
                'Agent comparison - Existing: ' +
                    normalizedExistingIncludedAgents +
                    ' vs New: ' +
                    normalizedNewIncludedAgents
            );
            System.debug(
                'Agency comparison - Existing: ' +
                    normalizedExistingIncludedAgencies +
                    ' vs New: ' +
                    normalizedNewIncludedAgencies
            );
            System.debug('Agents match: ' + agentsMatch + ', Agencies match: ' + agenciesMatch);

            return agentsMatch && agenciesMatch;
        } catch (Exception e) {
            System.debug('Error comparing agent/agency filters: ' + e.getMessage());
            return false;
        }
    }

    /**
     * @description Normalizes agent/agency strings for comparison by sorting and removing duplicates
     * @param agentAgencyString The agent/agency string to normalize
     * @return String The normalized string
     */
    private static String normalizeAgentAgencyString(String agentAgencyString) {
        if (String.isBlank(agentAgencyString)) {
            return '';
        }

        // Split by comma, trim each item, and filter out empty strings
        List<String> items = new List<String>();
        for (String item : agentAgencyString.split(',')) {
            String trimmed = item.trim().replaceAll('^[\'"]|[\'"]$', ''); // Remove quotes
            if (String.isNotBlank(trimmed)) {
                items.add(trimmed);
            }
        }

        // Sort and join back
        items.sort();
        return String.join(items, ',');
    }

    /**
     * @description Normalizes a where clause for comparison by removing extra spaces and standardizing formatting
     * @param whereClause The where clause to normalize
     * @return String The normalized where clause
     */
    private static String normalizeWhereClause(String whereClause) {
        if (String.isBlank(whereClause)) {
            return '';
        }

        // Remove extra whitespace and standardize
        String normalized = whereClause.trim();

        // Replace multiple spaces with single space
        normalized = normalized.replaceAll('\\s+', ' ');

        // Remove spaces around operators for consistent comparison
        normalized = normalized.replaceAll('\\s*=\\s*', ' = ');
        normalized = normalized.replaceAll('\\s*!=\\s*', ' != ');
        normalized = normalized.replaceAll('\\s*>\\s*', ' > ');
        normalized = normalized.replaceAll('\\s*<\\s*', ' < ');
        normalized = normalized.replaceAll('\\s*>=\\s*', ' >= ');
        normalized = normalized.replaceAll('\\s*<=\\s*', ' <= ');
        normalized = normalized.replaceAll('\\s+LIKE\\s+', ' LIKE ');
        normalized = normalized.replaceAll('\\s+NOT\\s+LIKE\\s+', ' NOT LIKE ');
        normalized = normalized.replaceAll('\\s+AND\\s+', ' AND ');
        normalized = normalized.replaceAll('\\s+OR\\s+', ' OR ');

        // Remove spaces around parentheses
        normalized = normalized.replaceAll('\\s*\\(\\s*', '(');
        normalized = normalized.replaceAll('\\s*\\)\\s*', ')');

        return normalized;
    }
}
