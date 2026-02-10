/**
 * @description Service class for policy stage transitions via progress indicator.
 *              Validates special action stages (Won/Lost) and delegates regular
 *              transitions to Salesforce validation rules.
 * @author Sumee
 * @date 2026-02-10
 */
public with sharing class RI_PolicyStageService {
    /**
     * @description Validates if a stage transition requires special handling.
     *              For regular stages (Pre-Qual → Pending), allows direct update.
     *              For terminal stages (Written (Sold), Not Written(Not Sold)), triggers special modals.
     * @param policyId The policy record ID
     * @param targetStage The target stage value
     * @return StageValidationResult with validation status and special action info
     */
    @AuraEnabled
    public static StageValidationResult validateStageTransition(Id policyId, String targetStage) {
        StageValidationResult result = new StageValidationResult();
        result.isValid = true;
        result.requiresSpecialAction = false;

        try {
            // CRUD check
            if (!Schema.sObjectType.VRNA__Policy__c.isUpdateable()) {
                result.isValid = false;
                result.errorMessage = 'You do not have permission to update this policy.';
                return result;
            }

            // Check if target stage requires special action (Won/Lost modal)
            if (isSpecialActionStage(targetStage)) {
                result.requiresSpecialAction = true;
                result.specialActionType = getSpecialActionType(targetStage);
                // Return early - special action modals handle their own validation
                return result;
            }

            // For regular stages, allow the transition
            // Salesforce validation rules will enforce required fields on update
            result.isValid = true;
        } catch (Exception e) {
            result.isValid = false;
            result.errorMessage = 'Error validating stage transition: ' + e.getMessage();
            Logger.error('validateStageTransition error', e);
            Logger.saveLog();
        }

        return result;
    }

    /**
     * @description Checks if stage is a special action stage (Written Sold / Not Written)
     */
    private static Boolean isSpecialActionStage(String stageValue) {
        if (String.isBlank(stageValue)) {
            return false;
        }
        String lowerValue = stageValue.toLowerCase();
        return lowerValue.contains('written (sold)') || lowerValue.contains('not written');
    }

    /**
     * @description Gets the special action type for a stage
     */
    private static String getSpecialActionType(String stageValue) {
        if (String.isBlank(stageValue)) {
            return null;
        }
        String lowerValue = stageValue.toLowerCase();
        if (lowerValue.contains('written (sold)')) {
            return 'won';
        }
        if (lowerValue.contains('not written')) {
            return 'lost';
        }
        return null;
    }

    // ==================== INNER CLASS ====================

    public class StageValidationResult {
        @AuraEnabled
        public Boolean isValid;
        @AuraEnabled
        public String errorMessage;
        @AuraEnabled
        public Boolean requiresSpecialAction;
        @AuraEnabled
        public String specialActionType;
    }
}
