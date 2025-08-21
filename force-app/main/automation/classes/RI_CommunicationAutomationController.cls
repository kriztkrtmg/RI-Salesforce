/**
 * @description Controller for Communication Automation LWC
 *              Handles saving automation configurations including email, SMS, and task settings
 * @author Binod Mishra
 */
@SuppressWarnings('PMD.ExcessivePublicCount')
public with sharing class RI_CommunicationAutomationController {
    /**
     * @description Saves a communication automation with its related configurations
     * @param automationData The automation configuration data
     * @return String The ID of the created automation
     */
    @AuraEnabled
    public static String saveAutomation(RI_CommAutomationWrapperHelper.AutomationData automationData) {
        return RI_CommAutomationSaveHelper.saveAutomation(automationData);
    }

    /**
     * @description Loads an existing automation with its related configurations
     * @param automationId The ID of the automation to load
     * @return RI_CommAutomationWrapperHelper.AutomationData The automation configuration data
     */
    @AuraEnabled
    public static RI_CommAutomationWrapperHelper.AutomationData loadAutomation(String automationId) {
        return RI_CommAutomationLoadHelper.loadAutomation(automationId);
    }

    /**
     * @description Updates an existing communication automation with its related configurations
     * @param automationId The ID of the automation to update
     * @param automationData The automation configuration data
     * @return String The ID of the updated automation
     */
    @AuraEnabled
    public static String updateAutomation(
        String automationId,
        RI_CommAutomationWrapperHelper.AutomationData automationData
    ) {
        return RI_CommAutomationSaveHelper.updateAutomation(automationId, automationData);
    }

    /**
     * @description Gets available email templates
     * @return List<Map<String, String>> List of email templates with ID and name
     */
    @AuraEnabled(cacheable=true)
    public static List<Map<String, String>> getEmailTemplates() {
        return RI_CommAutomationEmailTemplateHelper.getEmailTemplates();
    }

    /**
     * @description Parses a datetime string from the LWC and converts to user's timezone
     * @param dateTimeString The datetime string from the input field (in user's local timezone)
     * @return DateTime The parsed datetime in user's timezone
     */

    /**
     * @description Retrieves all communication automations ordered by creation date
     * @return List<Communication_Automation__c> List of all automations
     */
    @AuraEnabled
    public static List<Communication_Automation__c> getAllAutomations() {
        return RI_CommAutomationLoadHelper.getAllAutomations();
    }

    /**
     * @description Starts an automation by setting it to active and scheduling it
     * @param automationId The ID of the automation to start
     * @return String Success message
     */
    @AuraEnabled
    public static String startAutomation(String automationId) {
        return RI_CommAutomationLifecycleHelper.startAutomation(automationId);
    }

    /**
     * @description Stops an automation by setting it to inactive and removing its schedule
     * @param automationId The ID of the automation to stop
     * @return String Success message
     */
    @AuraEnabled
    public static String stopAutomation(String automationId) {
        return RI_CommAutomationLifecycleHelper.stopAutomation(automationId);
    }

    /**
     * @description Deletes an automation and all its related records
     * @param automationId The ID of the automation to delete
     * @return String Success message
     */
    @AuraEnabled
    public static String deleteAutomation(String automationId) {
        return RI_CommAutomationLifecycleHelper.deleteAutomation(automationId);
    }

    /**
     * @description Gets record counts for all automations based on their where clauses
     * @return List<RI_CommAutomationWrapperHelper.RecordCountWrapper> List of automation record counts
     */
    @AuraEnabled
    public static List<RI_CommAutomationWrapperHelper.RecordCountWrapper> getAutomationRecordCounts() {
        return RI_CommAutomationDashboardHelper.getAutomationRecordCounts();
    }

    /**
     * @description Gets summary counts for automation dashboard
     * @return Map<String, Integer> Summary counts for active, inactive, daily, and today
     */
    @AuraEnabled
    public static Map<String, Integer> getAutomationSummaryCounts() {
        return RI_CommAutomationDashboardHelper.getAutomationSummaryCounts();
    }

    /**
     * @description Gets skipped automation records for a specific automation
     * @param automationId The ID of the communication automation
     * @param startDateStr Start date for filtering (optional)
     * @param endDateStr End date for filtering (optional)
     * @return List<RI_CommAutomationWrapperHelper.SkippedAutomationWrapper> List of skipped automation records
     */
    @AuraEnabled
    public static List<RI_CommAutomationWrapperHelper.SkippedAutomationWrapper> getSkippedAutomationRecords(
        String automationId,
        String startDateStr,
        String endDateStr
    ) {
        return RI_CommAutomationSkippedHelper.getSkippedAutomationRecords(automationId, startDateStr, endDateStr);
    }

    /**
     * @description Returns up to maxRecords records for the given automation using its target object and where clause
     * @param automationId The automation ID
     * @param maxRecords Optional max number of records to return (defaults to 200)
     * @return List<RI_CommAutomationWrapperHelper.AutomationListRecord> List of automation records
     */
    @AuraEnabled
    public static List<RI_CommAutomationWrapperHelper.AutomationListRecord> getAutomationRecords(
        String automationId,
        Integer maxRecords
    ) {
        return RI_CommAutomationRecordsHelper.getAutomationRecords(automationId, maxRecords);
    }

    /**
     * @description Validates a condition (where clause) against a target object and returns record count
     * @param targetObject API name of the SObject (e.g., Account)
     * @param whereClause The condition to validate (without the WHERE keyword)
     * @return RI_CommAutomationWrapperHelper.ConditionValidationResult Validation result with record count
     */
    @AuraEnabled
    public static RI_CommAutomationWrapperHelper.ConditionValidationResult validateCondition(
        String targetObject,
        String whereClause
    ) {
        return RI_CommAutomationValidationHelper.validateCondition(targetObject, whereClause);
    }

    /**
     * @description Returns a curated list of fields for Policy object for building conditions
     * @return List<Map<String, Object>> List of field options for Policy object
     */
    @AuraEnabled(cacheable=true)
    public static List<Map<String, Object>> getPolicyFieldOptions() {
        return RI_CommunicationAutomationFieldHelper.getPolicyFieldOptions();
    }

    /**
     * @description Returns a list of agents for selection
     * @return List<Map<String, String>> List of agent options
     */
    @AuraEnabled(cacheable=true)
    public static List<Map<String, String>> getAgentOptions() {
        return RI_CommAutomationOptionsHelper.getAgentOptions();
    }

    /**
     * @description Returns a list of agencies for selection
     * @return List<Map<String, String>> List of agency options
     */
    @AuraEnabled(cacheable=true)
    public static List<Map<String, String>> getAgencyOptions() {
        return RI_CommAutomationOptionsHelper.getAgencyOptions();
    }

    /**
     * @description Gets email template preview data
     * @param templateId The ID of the email template
     * @return Map<String, Object> Template preview data
     */
    @AuraEnabled
    public static Map<String, Object> getEmailTemplatePreview(String templateId) {
        return RI_CommAutomationEmailTemplateHelper.getEmailTemplatePreview(templateId);
    }

    /**
     * @description Checks if an automation with the same condition and communication types already exists
     * @param targetObject The target object for the automation
     * @param whereClause The condition to check for duplicates
     * @param lifecycleStage The lifecycle stage (optional, for additional filtering)
     * @param enableEmail Whether email communication is enabled
     * @param enableSMS Whether SMS communication is enabled
     * @param enableTask Whether task communication is enabled
     * @param excludeAutomationId The automation ID to exclude from duplicate check
     * @return Map<String, Object> Contains duplicate info and existing automation details
     */
    @SuppressWarnings('PMD.ExcessiveParameterList')
    @AuraEnabled
    public static Map<String, Object> checkDuplicateAutomation(
        String targetObject,
        String whereClause,
        String lifecycleStage,
        Boolean enableEmail,
        Boolean enableSMS,
        Boolean enableTask,
        String excludeAutomationId
    ) {
        return RI_CommAutomationValidationHelper.checkDuplicateAutomation(
            targetObject,
            whereClause,
            lifecycleStage,
            enableEmail,
            enableSMS,
            enableTask,
            excludeAutomationId
        );
    }

    /**
     * @description Gets the name of a record by its ID
     * @param recordId The ID of the record
     * @param targetObject The target object type
     * @return String The name of the record
     */
    @AuraEnabled
    public static String getRecordName(String recordId, String targetObject) {
        return RI_CommunicationAutomationRecordHelper.getRecordName(recordId, targetObject);
    }
}
