/**
 * @description Helper class for loading automation configurations
 *              Handles complex automation loading with proper error handling
 * @author Binod Mishra
 * @date 2025
 */
public with sharing class RI_CommAutomationLoader {
    /**
     * @description Loads automation configuration with all related records
     * @param automationId The ID of the automation to load
     * @return Communication_Automation__c The loaded automation or null if not found
     */
    public static Communication_Automation__c loadAutomation(Id automationId) {
        try {
            Logger.info('Loading automation with ID: ' + automationId);

            // Validate input and schema access
            if (automationId == null || !validateSchemaAccess()) {
                Logger.warn('Schema access check failed for automation ID: ' + automationId);
                return null;
            }

            // Execute query and return result
            return executeAutomationQuery(automationId);
        } catch (Exception e) {
            Logger.error('Error loading automation: ' + e.getMessage(), e);
            return null;
        }
    }

    /**
     * @description Validates schema access for the core automation objects.
     *              We intentionally do NOT require access to setup objects such as OrgWideEmailAddress
     *              so that standard users with access to automation metadata can still execute
     *              immediate and scheduled automations.
     * @return Boolean True if all required objects are accessible
     */
    private static Boolean validateSchemaAccess() {
        Boolean hasAccess =
            Schema.sObjectType.Communication_Automation__c.isAccessible() &&
            Schema.sObjectType.Email_Automation__c.isAccessible() &&
            Schema.sObjectType.SMS_Automation__c.isAccessible() &&
            Schema.sObjectType.Task_Automation__c.isAccessible();

        if (!hasAccess) {
            Logger.warn('validateSchemaAccess - missing access to one or more core automation objects');
            Logger.saveLog();
        }

        return hasAccess;
    }

    /**
     * @description Executes the automation query and processes results
     * @param automationId The ID of the automation to load
     * @return Communication_Automation__c The loaded automation or null if not found
     */
    @SuppressWarnings('PMD.ApexCRUDViolation')
    private static Communication_Automation__c executeAutomationQuery(Id automationId) {
        List<Communication_Automation__c> automations = [
            SELECT
                Id,
                Name,
                Target_Object__c,
                Lifecycle_Stage__c,
                Period__c,
                Sub_Menu__c,
                Biz_Days_From_Anchor__c,
                Schedule_Frequency__c,
                Catchup_Baseline_Time__c,
                Execution_Time__c,
                Is_Active__c,
                Description__c,
                OwnerId,
                Owner.Profile.Name,
                Where_Clause__c,
                Last_Execution_Time__c,
                Next_Execution_Time__c,
                Target_Agencies__c,
                Target_Producers__c,
                Type__c,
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

        return processQueryResults(automations, automationId);
    }

    /**
     * @description Processes query results and returns automation
     * @param automations List of automations from query
     * @param automationId The original automation ID
     * @return Communication_Automation__c The loaded automation or null if not found
     */
    private static Communication_Automation__c processQueryResults(
        List<Communication_Automation__c> automations,
        Id automationId
    ) {
        Logger.info('Query returned ' + automations.size() + ' automations');

        if (automations.isEmpty()) {
            Logger.warn('No automation found for ID: ' + automationId);
            return null;
        }

        Communication_Automation__c automation = automations[0];
        Logger.info(
            'Successfully loaded automation: ' + automation.Name + ' (Is_Active__c: ' + automation.Is_Active__c + ')'
        );
        return automation;
    }
}
