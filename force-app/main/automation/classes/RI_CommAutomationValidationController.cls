/**
 * @description Validation controller for Communication Automation operations
 *              Handles validation and duplicate checking operations
 * @author Binod Mishra
 * @date 2025
 */
public with sharing class RI_CommAutomationValidationController {
    /**
     * @description Validates the automation condition and returns preview details.
     * @param targetObject Target object API name used for the automation.
     * @param whereClause Dynamic WHERE clause supplied by the builder (without WHERE).
     * @param targetAgencies Comma-separated agency identifiers to scope the automation.
     * @param targetProducers Comma-separated producer identifiers for filtering.
     * @param ownerId Owner Id used for default producer scoping.
     * @return Condition validation result including record counts and errors.
     */
    @AuraEnabled(cacheable=true)
    @SuppressWarnings('PMD.ExcessiveParameterList')
    public static RI_CommAutomationWrapperHelper.ConditionValidationResult validateCondition(
        String targetObject,
        String whereClause,
        String targetAgencies,
        String targetProducers,
        Id ownerId
    ) {
        return RI_CommAutomationValidationHelper.validateCondition(
            targetObject,
            whereClause,
            targetAgencies,
            targetProducers,
            ownerId
        );
    }

    /**
     * @description Checks for duplicate automations with matching criteria and lifecycle.
     * @param targetObject Target object API name used for the automation.
     * @param whereClause Dynamic WHERE clause supplied by the builder (without WHERE).
     * @param lifecycleStage Lifecycle stage being automated.
     * @param enableEmail Whether the automation sends email communications.
     * @param enableSMS Whether the automation sends SMS communications.
     * @param enableTask Whether the automation creates tasks.
     * @param excludeAutomationId Automation Id to exclude from the duplicate search.
     * @param targetAgencies Comma-separated agency identifiers to scope the automation.
     * @param targetProducers Comma-separated producer identifiers for filtering.
     * @param ownerId Owner Id used for default producer scoping.
     * @return Map of duplicate detection flags and matched automations.
     */
    @AuraEnabled(cacheable=true)
    @SuppressWarnings('PMD.ExcessiveParameterList')
    public static Map<String, Object> checkDuplicateAutomation(
        String targetObject,
        String whereClause,
        String lifecycleStage,
        Boolean enableEmail,
        Boolean enableSMS,
        Boolean enableTask,
        String excludeAutomationId,
        String targetAgencies,
        String targetProducers,
        Id ownerId
    ) {
        return RI_CommAutomationValidationHelper.checkDuplicateAutomation(
            targetObject,
            whereClause,
            lifecycleStage,
            enableEmail,
            enableSMS,
            enableTask,
            excludeAutomationId,
            targetAgencies,
            targetProducers,
            ownerId
        );
    }
}
