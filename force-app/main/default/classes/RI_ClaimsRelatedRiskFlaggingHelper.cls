/**
 * @description Helper class for claims-related risk flagging
 */
public with sharing class RI_ClaimsRelatedRiskFlaggingHelper {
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
     * @description Fetches policies with claims-related risk fields
     * @param policyIds Set of policy IDs
     * @return Map of policy IDs to policy records
     */
    public static Map<Id, VRNA__Policy__c> fetchClaimsRelatedPolicies(Set<Id> policyIds) {
        if (!Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
            return new Map<Id, VRNA__Policy__c>();
        } else {
            return new Map<Id, VRNA__Policy__c>(
                [
                    SELECT Id, Claims_Related_Risk__c
                    FROM VRNA__Policy__c
                    WHERE Id IN :policyIds
                ]
            );
        }
    }

    /**
     * @description Updates claims-related risk flags on policies
     * @param policiesToAllRelatedClaims Map of policies to their related claims
     * @param policiesMap Map of policy IDs to policy records
     */
    public static void updateClaimsRelatedRiskFlags(
        Map<Id, List<VRNA__Claims__c>> policiesToAllRelatedClaims,
        Map<Id, VRNA__Policy__c> policiesMap
    ) {
        if (!Schema.sObjectType.VRNA__Policy__c.isUpdateable()) {
            return;
        }

        List<VRNA__Policy__c> policiesToUpdate = new List<VRNA__Policy__c>();

        for (Id policyId : policiesToAllRelatedClaims.keySet()) {
            VRNA__Policy__c policy = policiesMap.get(policyId);
            if (policy == null) {
                continue;
            }

            List<VRNA__Claims__c> relatedClaims = policiesToAllRelatedClaims.get(policyId);
            if (relatedClaims == null) {
                continue;
            }

            List<String> newRiskFlags = new List<String>(evaluateClaimsRelatedRiskFlags(policy, relatedClaims));
            newRiskFlags.sort();
            String newSortedRiskFlags = String.join(newRiskFlags, ';');

            List<String> existingRiskFlags = policy.Claims_Related_Risk__c != null
                ? policy.Claims_Related_Risk__c.split(';')
                : new List<String>();
            existingRiskFlags.sort();
            String existingSortedRiskFlags = String.join(existingRiskFlags, ';');

            if (newSortedRiskFlags != existingSortedRiskFlags) {
                policy.Claims_Related_Risk__c = newSortedRiskFlags;
                policiesToUpdate.add(policy);
            }
        }

        if (!policiesToUpdate.isEmpty()) {
            update policiesToUpdate;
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
            if (riskFlags.contains('Recent_Claims_Filed')) {
                riskFlags.remove('Recent_Claims_Filed');
            }
        }

        // Flag or unflag 'Multiple_Claims'
        if (relatedClaims.size() > 1) {
            riskFlags.add('Multiple_Claims');
        } else {
            if (riskFlags.contains('Multiple_Claims')) {
                riskFlags.remove('Multiple_Claims');
            }
        }

        // Flag or unflag 'Open_or_Unresolved_Claims'
        if (hasAnyOpenClaims(relatedClaims)) {
            riskFlags.add('Open_or_Unresolved_Claims');
        } else {
            if (riskFlags.contains('Open_or_Unresolved_Claims')) {
                riskFlags.remove('Open_or_Unresolved_Claims');
            }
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
