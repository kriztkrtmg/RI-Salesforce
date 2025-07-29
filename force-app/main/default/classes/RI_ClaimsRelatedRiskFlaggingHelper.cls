/**
 * @description Helper class for claims-related risk flagging
 */
public with sharing class RI_ClaimsRelatedRiskFlaggingHelper {
    /**
     * @description Processes claims-related risk flags for a list of policies
     * @param scope List of policies to evaluate
     * @param policiesToUpdate Map of policies to update
     * @return Map of policies to update
     */
    public static Map<Id, VRNA__Policy__c> processClaimsRelatedRiskFlags(
        List<VRNA__Policy__c> scope,
        Map<Id, VRNA__Policy__c> policiesToUpdate
    ) {
        if (scope == null || scope.isEmpty()) {
            return policiesToUpdate;
        }

        Set<Id> policyIds = new Set<Id>();

        // Extract policy IDs from scope
        for (VRNA__Policy__c policy : scope) {
            if (policy.Id != null) {
                policyIds.add(policy.Id);
            }
        }

        Map<Id, List<VRNA__Claims__c>> policiesToAllRelatedClaims = fetchPoliciesToAllRelatedClaims(policyIds);

        for (VRNA__Policy__c policy : scope) {
            List<VRNA__Claims__c> relatedClaims = policiesToAllRelatedClaims.get(policy.Id);
            if (relatedClaims == null) {
                relatedClaims = new List<VRNA__Claims__c>();
            }

            Set<String> newFlags = evaluateClaimsRelatedRiskFlags(policy, relatedClaims);
            String existingFlags = policy.Claims_Related_Risk__c;

            if (RI_PolicyRiskFlagging.isNotEqual(newFlags, existingFlags)) {
                List<String> newRiskFlags = new List<String>(newFlags);
                newRiskFlags.sort();
                String newSortedRiskFlags = String.join(newRiskFlags, ';');

                VRNA__Policy__c updatedPolicy = RI_PolicyRiskFlagging.getOrCreateUpdatedPolicy(
                    policy.Id,
                    policiesToUpdate
                );
                updatedPolicy.Claims_Related_Risk__c = newSortedRiskFlags;
            }
        }

        return policiesToUpdate;
    }

    /**
     * @description Fetches all claims related to given policies
     * @param policyIds Set of policy IDs
     * @return Map of policy IDs to lists of related claims
     */
    public static Map<Id, List<VRNA__Claims__c>> fetchPoliciesToAllRelatedClaims(Set<Id> policyIds) {
        Map<Id, List<VRNA__Claims__c>> policiesToAllRelatedClaims = new Map<Id, List<VRNA__Claims__c>>();

        if (!Schema.sObjectType.VRNA__Claims__c.isAccessible()) {
            return policiesToAllRelatedClaims;
        } else {
            if (policyIds.isEmpty()) {
                return policiesToAllRelatedClaims;
            } else {
                for (VRNA__Claims__c claim : [
                    SELECT Id, VRNA__Policy__c, VRNA__Status__c
                    FROM VRNA__Claims__c
                    WHERE VRNA__Policy__c IN :policyIds
                ]) {
                    if (!policiesToAllRelatedClaims.containsKey(claim.VRNA__Policy__c)) {
                        policiesToAllRelatedClaims.put(claim.VRNA__Policy__c, new List<VRNA__Claims__c>());
                    }
                    policiesToAllRelatedClaims.get(claim.VRNA__Policy__c).add(claim);
                }

                return policiesToAllRelatedClaims;
            }
        }
    }

    /**
     * @description Evaluates claims-related risk flags for a policy
     * @param policy Policy to evaluate
     * @param relatedClaims List of claims related to the policy
     * @return Set of risk flags
     */
    private static Set<String> evaluateClaimsRelatedRiskFlags(
        VRNA__Policy__c policy,
        List<VRNA__Claims__c> relatedClaims
    ) {
        Set<String> riskFlags = new Set<String>();

        // Maintain existing risk flags
        if (policy.Claims_Related_Risk__c != null) {
            riskFlags.addAll(policy.Claims_Related_Risk__c.split(';'));
        }

        // Flag or unflag 'Recent_Claims_Filed'
        if (relatedClaims.size() > 0) {
            riskFlags.add('Recent_Claims_Filed');
        } else {
            riskFlags.remove('Recent_Claims_Filed');
        }

        // Flag or unflag 'Multiple_Claims'
        if (relatedClaims.size() > 1) {
            riskFlags.add('Multiple_Claims');
        } else {
            riskFlags.remove('Multiple_Claims');
        }

        // Flag or unflag 'Open_or_Unresolved_Claims'
        if (hasAnyOpenClaims(relatedClaims)) {
            riskFlags.add('Open_or_Unresolved_Claims');
        } else {
            riskFlags.remove('Open_or_Unresolved_Claims');
        }

        return riskFlags;
    }

    /**
     * @description Checks if any claims in the list have an 'Open' status
     * @param relatedClaims List of claims to check
     * @return True if any claim has 'Open' status, false otherwise
     */
    private static Boolean hasAnyOpenClaims(List<VRNA__Claims__c> relatedClaims) {
        for (VRNA__Claims__c claim : relatedClaims) {
            if (claim.VRNA__Status__c == 'Open') {
                return true;
            }
        }
        return false;
    }
}
