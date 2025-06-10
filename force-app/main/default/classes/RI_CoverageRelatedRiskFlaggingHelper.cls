/**
 * @description Helper class for coverage-related risk flagging
 */
public with sharing class RI_CoverageRelatedRiskFlaggingHelper {
    /**
     * @description Updates coverage-related risk flags on policies
     * @param currentPolicies List of policies to evaluate
     */
    public static void updateCoverageRelatedRiskFlags(List<VRNA__Policy__c> currentPolicies) {
        if (!Schema.sObjectType.VRNA__Policy__c.isUpdateable()) {
            return;
        }

        List<VRNA__Policy__c> policiesToUpdate = new List<VRNA__Policy__c>();

        for (VRNA__Policy__c policy : currentPolicies) {
            Set<String> riskFlags = evaluateCoverageRelatedRiskFlags(policy);
            String newRiskFlags = String.join(new List<String>(riskFlags), ';');

            if (newRiskFlags != policy.Coverage_Related_Risk__c) {
                policy.Coverage_Related_Risk__c = newRiskFlags;
                policiesToUpdate.add(policy);
            }
        }

        if (!policiesToUpdate.isEmpty()) {
            update policiesToUpdate;
        }
    }

    /**
     * @description Evaluates coverage-related risk flags for a policy
     * @param policy Policy to evaluate
     * @return Set of risk flags
     */
    private static Set<String> evaluateCoverageRelatedRiskFlags(VRNA__Policy__c policy) {
        Set<String> riskFlags = new Set<String>();

        // Maintain existing risk flags
        if (policy.Coverage_Related_Risk__c != null) {
            riskFlags.addAll(policy.Coverage_Related_Risk__c.split(';'));
        }

        // Add risk flags based on conditions
        riskFlags.add('Monoline_Policy');

        return riskFlags;
    }
}
