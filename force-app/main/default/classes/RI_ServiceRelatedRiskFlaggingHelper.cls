/**
 * @description Helper class for service-related risk flagging. Computes Service_Related_Risks__c
 * values — currently only No_Endorsement_Or_Claim_This_Term, used by Renewal Spotlight Filter #4.
 */
public with sharing class RI_ServiceRelatedRiskFlaggingHelper {
    private static final String FLAG_NO_ENDORSEMENT_OR_CLAIM = 'No_Endorsement_Or_Claim_This_Term';

    /**
     * @description Processes service-related risk flags for a list of policies.
     * @param scope List of policies to evaluate. Must include VRNA__Effective_Date__c,
     *              VRNA__Expiration_Date__c, Service_Related_Risks__c.
     * @param policiesToUpdate Map of policies pending update — mutated in place.
     * @return The same map for fluent chaining.
     */
    public static Map<Id, VRNA__Policy__c> processServiceRelatedRiskFlags(
        List<VRNA__Policy__c> scope,
        Map<Id, VRNA__Policy__c> policiesToUpdate
    ) {
        if (scope == null || scope.isEmpty()) {
            return policiesToUpdate;
        }

        Set<Id> policiesWithEndorsement = fetchPoliciesWithEndorsementThisTerm(scope);
        Set<Id> policiesWithClaim = fetchPoliciesWithClaim(scope);

        for (VRNA__Policy__c policy : scope) {
            Boolean hasEndorsement = policiesWithEndorsement.contains(policy.Id);
            Boolean hasClaim = policiesWithClaim.contains(policy.Id);

            Set<String> newFlags = evaluateFlags(policy, hasEndorsement, hasClaim);
            String existingFlags = policy.Service_Related_Risks__c;

            if (RI_PolicyRiskFlagging.isNotEqual(newFlags, existingFlags)) {
                List<String> sorted = new List<String>(newFlags);
                sorted.sort();
                VRNA__Policy__c updated = RI_PolicyRiskFlagging.getOrCreateUpdatedPolicy(policy.Id, policiesToUpdate);
                updated.Service_Related_Risks__c = String.join(sorted, ';');
            }
        }

        return policiesToUpdate;
    }

    @TestVisible
    private static Set<String> evaluateFlags(VRNA__Policy__c policy, Boolean hasEndorsement, Boolean hasClaim) {
        Set<String> flags = new Set<String>();
        if (policy == null) {
            return flags;
        }

        if (!String.isBlank(policy.Service_Related_Risks__c)) {
            flags.addAll(policy.Service_Related_Risks__c.split(';'));
        }

        if (!hasEndorsement && !hasClaim) {
            flags.add(FLAG_NO_ENDORSEMENT_OR_CLAIM);
        } else {
            flags.remove(FLAG_NO_ENDORSEMENT_OR_CLAIM);
        }

        return flags;
    }

    private static Set<Id> fetchPoliciesWithEndorsementThisTerm(List<VRNA__Policy__c> scope) {
        Set<Id> result = new Set<Id>();
        if (!Schema.sObjectType.VRNA__Change_Request_Endorsement__c.isAccessible()) {
            return result;
        }

        Set<Id> policyIds = new Map<Id, VRNA__Policy__c>(scope).keySet();
        for (VRNA__Change_Request_Endorsement__c pch : [
            SELECT VRNA__Policy__c
            FROM VRNA__Change_Request_Endorsement__c
            WHERE
                VRNA__Policy__c IN :policyIds
                AND VRNA__Type__c = 'Endorsement'
                AND VRNA__Status__c = 'Finished'
                AND VRNA__Is_Pushed__c = TRUE
        ]) {
            result.add(pch.VRNA__Policy__c);
        }

        return result;
    }

    /**
     * @description Returns IDs of policies that have any related claim. Each policy
     * term is a distinct VRNA__Policy__c record, so claims linked to a policy are
     * inherently this-term — no date filter required.
     */
    private static Set<Id> fetchPoliciesWithClaim(List<VRNA__Policy__c> scope) {
        Set<Id> result = new Set<Id>();
        if (!Schema.sObjectType.VRNA__Claims__c.isAccessible()) {
            return result;
        }

        Set<Id> policyIds = new Map<Id, VRNA__Policy__c>(scope).keySet();
        for (VRNA__Claims__c claim : [
            SELECT VRNA__Policy__c
            FROM VRNA__Claims__c
            WHERE VRNA__Policy__c IN :policyIds
        ]) {
            result.add(claim.VRNA__Policy__c);
        }

        return result;
    }
}
