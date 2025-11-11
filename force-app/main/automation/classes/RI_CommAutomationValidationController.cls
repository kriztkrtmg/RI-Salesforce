/**
 * @description Validation controller for Communication Automation operations
 *              Handles validation and duplicate checking operations
 * @author Binod Mishra
 * @date 2025
 */
public with sharing class RI_CommAutomationValidationController {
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
