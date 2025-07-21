/**
 * @description Helper class for coverage-related risk flagging
 */
public with sharing class RI_CoverageRelatedRiskFlaggingHelper {
    /**
     * @description Processes coverage-related risk flags for a list of policies
     * @param scope List of policies to evaluate
     * @param policiesToUpdate Map of policies to update
     * @return Map of policies to update
     */
    public static Map<Id, VRNA__Policy__c> processCoverageRelatedRiskFlags(
        List<VRNA__Policy__c> scope,
        Map<Id, VRNA__Policy__c> policiesToUpdate
    ) {
        if (scope == null || scope.isEmpty()) {
            return policiesToUpdate;
        }

        for (VRNA__Policy__c policy : scope) {
            Set<String> newFlags = evaluateCoverageRelatedRiskFlags(policy);
            String existingFlags = policy.Coverage_Related_Risk__c;

            if (RI_PolicyRiskFlagging.isNotEqual(newFlags, existingFlags)) {
                List<String> newRiskFlags = new List<String>(newFlags);
                newRiskFlags.sort();
                String newSortedRiskFlags = String.join(newRiskFlags, ';');

                VRNA__Policy__c updatedPolicy = RI_PolicyRiskFlagging.getOrCreateUpdatedPolicy(
                    policy.Id,
                    policiesToUpdate
                );
                updatedPolicy.Coverage_Related_Risk__c = newSortedRiskFlags;
            }
        }

        return policiesToUpdate;
    }

    /**
     * @description Evaluates coverage-related risk flags for a policy
     * @param policy Policy to evaluate
     * @return Set of risk flags
     */
    private static Set<String> evaluateCoverageRelatedRiskFlags(VRNA__Policy__c policy) {
        Set<String> riskFlags = new Set<String>();

        // If policy is null, return empty set
        if (policy == null) {
            return riskFlags;
        }

        // Maintain existing risk flags
        if (!String.isBlank(policy.Coverage_Related_Risk__c)) {
            riskFlags.addAll(policy.Coverage_Related_Risk__c.split(';'));
        }

        // Flag or unflag 'Monoline_Policy'
        if (policy.VRNA__Package_Type__c == 'Monoline') {
            riskFlags.add('Monoline_Policy');
        } else {
            riskFlags.remove('Monoline_Policy');
        }

        return riskFlags;
    }
}
