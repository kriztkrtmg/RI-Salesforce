/**
 * @description Helper class for Communication Automation loading operations
 * @author Binod Mishra
 * @date 2025
 */
public with sharing class RI_CommAutomationLoadHelper {
    /**
     * @description Loads an existing automation with its related configurations
     * @param automationId The ID of the automation to load
     * @return RI_CommAutomationWrapperHelper.AutomationData The automation configuration data
     */
    @SuppressWarnings('PMD.ApexCRUDViolation')
    public static RI_CommAutomationWrapperHelper.AutomationData loadAutomation(String automationId) {
        try {
            // Query the main automation with related records
            List<Communication_Automation__c> automations = [
                SELECT
                    Id,
                    Name,
                    Target_Object__c,
                    Lifecycle_Stage__c,
                    Period__c,
                    Sub_Menu__c,
                    Schedule_Frequency__c,
                    Execution_Time__c,
                    Is_Active__c,
                    Description__c,
                    OwnerId,
                    Type__c,
                    Target_Agencies__c,
                    Target_Producers__c,
                    Where_Clause__c,
                    Biz_Days_From_Anchor__c,
                    Is_Reschedule__c,
                    Reschedule_Reason__c,
                    Job_Id__c,
                    (
                        SELECT Id, Email_Template__c, Sender_Type__c, Recipient_Type__c, Contact_Field__c
                        FROM Email_Automations__r
                    ),
                    (
                        SELECT Id, SMS_Template__c, Recipient_Type__c, Custom_Message__c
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
                            Assignee_Queue__c,
                            Due_Date_Value__c,
                            Due_Date_Literal__c,
                            Dynamic_Days__c,
                            Task_Record_Type__c
                        FROM Task_Automations__r
                    )
                FROM Communication_Automation__c
                WHERE Id = :automationId
                LIMIT 1
            ];

            // Build the automation data object
            RI_CommAutomationWrapperHelper.AutomationData data = initializeAutomationData();

            // If automation is found, populate the data
            if (!automations.isEmpty()) {
                Communication_Automation__c automation = automations[0];
                data = populateAutomationData(automation);
            }

            return data;
        } catch (Exception e) {
            Logger.error('Error loading automation: ' + e.getMessage(), e);
            Logger.saveLog();

            // Return empty data instead of throwing exception
            return initializeAutomationData();
        }
    }

    /**
     * @description Initializes automation data with default values
     * @return RI_CommAutomationWrapperHelper.AutomationData The initialized automation data
     */
    private static RI_CommAutomationWrapperHelper.AutomationData initializeAutomationData() {
        RI_CommAutomationWrapperHelper.AutomationData data = new RI_CommAutomationWrapperHelper.AutomationData();

        // Initialize all properties to empty/default values
        data.automationName = '';
        data.targetObject = '';
        data.lifecycleStage = '';
        data.scheduleFrequency = 'Daily';
        data.executionTime = '';
        data.isActive = false;
        data.description = '';
        data.automationType = 'Custom';
        data.targetAgencies = '';
        data.targetProducers = '';
        data.whereClause = '';
        data.isReschedule = false;
        data.rescheduleReason = '';
        data.enableEmail = false;
        data.enableSMS = false;
        data.enableTask = false;
        data.emailTemplateId = '';
        data.emailSenderType = '';
        data.emailRecipientType = '';
        data.emailContactField = '';
        data.smsTemplate = '';
        data.smsRecipientType = '';
        data.smsCustomMessage = '';
        data.taskSubject = '';
        data.taskDescription = '';
        data.taskType = '';
        data.taskPriority = '';
        data.taskAssigneeType = '';
        data.taskAssigneeQueue = '';
        data.taskRecordType = '';
        data.taskDueDateValue = '';
        data.taskDueDateLiteral = '';
        data.taskDynamicDays = '';

        return data;
    }

    /**
     * @description Populates automation data from the automation record
     * @param automation The automation record
     * @return RI_CommAutomationWrapperHelper.AutomationData The populated automation data
     */
    private static RI_CommAutomationWrapperHelper.AutomationData populateAutomationData(
        Communication_Automation__c automation
    ) {
        RI_CommAutomationWrapperHelper.AutomationData data = new RI_CommAutomationWrapperHelper.AutomationData();

        // Populate basic automation data
        data.automationName = automation.Name;
        data.targetObject = automation.Target_Object__c;
        data.lifecycleStage = automation.Lifecycle_Stage__c;
        data.period = automation.Period__c;
        data.subMenu = automation.Sub_Menu__c;
        data.scheduleFrequency = automation.Schedule_Frequency__c;
        // Format the saved DateTime back to ISO using EST (America/New_York), matching
        // the save path in RI_CommAutomationSaveUtil.resolveDailyExecutionTime. Using the
        // running user's SF TZ here causes the time picker to shift by the EST→user-TZ
        // offset on reload (e.g. CDT user saves 04:45 EST, sees 03:45 on view).
        data.executionTime = automation.Execution_Time__c != null
            ? automation.Execution_Time__c.format('yyyy-MM-dd\'T\'HH:mm', 'America/New_York')
            : '';
        data.isActive = automation.Is_Active__c;
        data.description = automation.Description__c;
        data.ownerId = automation.OwnerId;
        data.whereClause = automation.Where_Clause__c;
        data.bizDaysFromAnchor = automation.Biz_Days_From_Anchor__c == null
            ? null
            : automation.Biz_Days_From_Anchor__c.intValue();
        data.automationType = String.isNotBlank(automation.Type__c) ? automation.Type__c : 'Custom';
        data.targetAgencies = automation.Target_Agencies__c;
        data.targetProducers = automation.Target_Producers__c;
        data.isReschedule = automation.Is_Reschedule__c;
        data.rescheduleReason = automation.Reschedule_Reason__c;

        // Populate email configuration
        data = populateEmailConfiguration(data, automation);

        // Populate SMS configuration
        data = populateSMSConfiguration(data, automation);

        // Populate task configuration
        data = populateTaskConfiguration(data, automation);

        return data;
    }

    /**
     * @description Populates email configuration from automation record
     * @param data The automation data object
     * @param automation The automation record
     * @return RI_CommAutomationWrapperHelper.AutomationData The updated automation data
     */
    private static RI_CommAutomationWrapperHelper.AutomationData populateEmailConfiguration(
        RI_CommAutomationWrapperHelper.AutomationData data,
        Communication_Automation__c automation
    ) {
        if (!automation.Email_Automations__r.isEmpty()) {
            Email_Automation__c emailAuto = automation.Email_Automations__r[0];
            data.enableEmail = true;
            data.emailTemplateId = emailAuto.Email_Template__c;
            data.emailSenderType = emailAuto.Sender_Type__c;
            data.emailRecipientType = emailAuto.Recipient_Type__c;
            data.emailContactField = emailAuto.Contact_Field__c;
        }
        return data;
    }

    /**
     * @description Populates SMS configuration from automation record
     * @param data The automation data object
     * @param automation The automation record
     * @return RI_CommAutomationWrapperHelper.AutomationData The updated automation data
     */
    private static RI_CommAutomationWrapperHelper.AutomationData populateSMSConfiguration(
        RI_CommAutomationWrapperHelper.AutomationData data,
        Communication_Automation__c automation
    ) {
        if (!automation.SMS_Automations__r.isEmpty()) {
            SMS_Automation__c smsAuto = automation.SMS_Automations__r[0];
            data.enableSMS = true;
            data.smsTemplate = smsAuto.SMS_Template__c;
            data.smsRecipientType = smsAuto.Recipient_Type__c;
            data.smsCustomMessage = smsAuto.Custom_Message__c;
        }
        return data;
    }

    /**
     * @description Populates task configuration from automation record
     * @param data The automation data object
     * @param automation The automation record
     * @return RI_CommAutomationWrapperHelper.AutomationData The updated automation data
     */
    private static RI_CommAutomationWrapperHelper.AutomationData populateTaskConfiguration(
        RI_CommAutomationWrapperHelper.AutomationData data,
        Communication_Automation__c automation
    ) {
        if (!automation.Task_Automations__r.isEmpty()) {
            Task_Automation__c taskAuto = automation.Task_Automations__r[0];
            data.enableTask = true;
            data.taskSubject = taskAuto.Task_Subject__c;
            data.taskDescription = taskAuto.Task_Description__c;
            data.taskType = taskAuto.Task_Type__c;
            data.taskPriority = taskAuto.Task_Priority__c;
            data.taskAssigneeType = taskAuto.Assignee_Type__c;
            data.taskAssigneeQueue = taskAuto.Assignee_Queue__c;
            data.taskRecordType = taskAuto.Task_Record_Type__c;
            data.taskDueDateValue = taskAuto.Due_Date_Value__c != null
                ? String.valueOf(taskAuto.Due_Date_Value__c)
                : '';
            data.taskDueDateLiteral = taskAuto.Due_Date_Literal__c;
            data.taskDynamicDays = taskAuto.Dynamic_Days__c != null ? String.valueOf(taskAuto.Dynamic_Days__c) : '';
        }
        return data;
    }

    /**
     * @description Retrieves all communication automations ordered by creation date
     * @return List<Communication_Automation__c> List of all automations
     */
    @SuppressWarnings('PMD.ApexCRUDViolation,PMD.ApexSOQLInjection, PMD.CyclomaticComplexity')
    public static List<Communication_Automation__c> getAllAutomations() {
        try {
            Logger.info('=== GETTING ALL AUTOMATIONS ===');

            if (
                !Schema.sObjectType.Communication_Automation__c.isAccessible() ||
                !Schema.sObjectType.Communication_Automation__c.isAccessible() ||
                !Schema.sObjectType.Email_Automation__c.isAccessible() ||
                !Schema.sObjectType.SMS_Automation__c.isAccessible() ||
                !Schema.sObjectType.Task_Automation__c.isAccessible()
            ) {
                return new List<Communication_Automation__c>();
            }

            // Get visible owner IDs based on user permissions
            List<Id> visibleOwnerIds = RI_CommAutomationUserPermissions.getVisibleOwnerIds();
            Boolean showAll = visibleOwnerIds.isEmpty(); // Empty list means show all

            String query =
                'SELECT ' +
                'Id, Name, Target_Object__c, Lifecycle_Stage__c, Period__c, Sub_Menu__c, Schedule_Frequency__c, ' +
                'Execution_Time__c, Is_Active__c, Description__c, Where_Clause__c, Biz_Days_From_Anchor__c, Type__c, Job_Id__c, ' +
                'Target_Agencies__c, Target_Producers__c, OwnerId, Owner.Name, Owner.Profile.Name, ' +
                'Last_Execution_Time__c, Next_Execution_Time__c, Is_Reschedule__c, Reschedule_Reason__c, ' +
                '(SELECT Id, Email_Template__c, Sender_Type__c, Recipient_Type__c, Contact_Field__c FROM Email_Automations__r), ' +
                '(SELECT Id, SMS_Template__c, Recipient_Type__c, Custom_Message__c FROM SMS_Automations__r), ' +
                '(SELECT Id, Task_Subject__c, Task_Description__c, Task_Type__c, Task_Priority__c, ' +
                'Assignee_Type__c, Assignee_Queue__c, Due_Date_Value__c, Due_Date_Literal__c, ' +
                'Dynamic_Days__c, Task_Record_Type__c FROM Task_Automations__r) ' +
                'FROM Communication_Automation__c ' +
                'WHERE Id != NULL AND Schedule_Frequency__c != \'Immediate\'';

            // Standard automations are now visible to everyone (but non-admins can't edit/delete/clone)
            // Removed filter that excluded Standard automations for non-admins

            // Add owner filter if not admin
            if (!showAll) {
                query += ' AND OwnerId IN :visibleOwnerIds';
            }

            query += ' ORDER BY CreatedDate DESC';

            List<Communication_Automation__c> automations = Database.query(query);

            Logger.info('Found ' + automations.size() + ' automations');
            for (Communication_Automation__c automation : automations) {
                Logger.info('Automation: ' + automation.Name + ' - Is_Active__c: ' + automation.Is_Active__c);
            }

            Logger.saveLog();
            return automations;
        } catch (Exception e) {
            Logger.error('Error retrieving automations: ' + e.getMessage(), e);
            Logger.saveLog();
            throw new AuraHandledException('Error retrieving automations: ' + e.getMessage());
        }
    }

    /**
     * @description Gets all available queue groups for task assignment
     * @return List of queue options with label and value
     */
    @AuraEnabled(cacheable=true)
    public static List<Map<String, String>> getQueueOptions() {
        try {
            List<Map<String, String>> queueOptions = new List<Map<String, String>>();

            // Add default option
            queueOptions.add(new Map<String, String>{ 'label' => 'Select Queue', 'value' => '' });

            // Query all queues with CRUD validation
            if (!Schema.sObjectType.Group.isAccessible()) {
                return queueOptions;
            }

            List<Group> queues = [
                SELECT Id, Name, DeveloperName
                FROM Group
                WHERE Type = 'Queue'
                ORDER BY Name ASC
            ];

            // Add queue options
            for (Group queue : queues) {
                queueOptions.add(new Map<String, String>{ 'label' => queue.Name, 'value' => queue.DeveloperName });
            }

            return queueOptions;
        } catch (Exception e) {
            Logger.error('Error getting queue options: ' + e.getMessage(), e);
            Logger.saveLog();
            throw new AuraHandledException('Error getting queue options: ' + e.getMessage());
        }
    }
}
