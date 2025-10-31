/**
 * @description Validation controller for Communication Automation operations
 *              Handles validation and duplicate checking operations
 * @author Binod Mishra
 * @date 2025
 */
public with sharing class RI_CommAutomationValidationController {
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
}
