/**
 * @description Helper class for Prior_Term_Claims_Related_Risk__c population. Reads the prior expired
 * policy's claims context and copies it onto the current policy. Driven nightly by
 * RI_PolicyRiskFlaggingScheduler.
 *
 * Automated flags (set-only — factual record, never cleared by automation):
 *   - Prior_Term_Recent_Claims     ← prior policy Claims_Related_Risk__c includes 'Recent_Claims_Filed'
 *   - Prior_Term_Multiple_Claims   ← prior policy Claims_Related_Risk__c includes 'Multiple_Claims'
 *
 * User-driven (NOT automated — preserved as-is on every batch run):
 *   - Prior_Term_High_Severity
 *   - Prior_Term_Open_Unresolved_Claims
 */
public with sharing class RI_PriorTermClaimsHelper {
    private static final String FLAG_RECENT = 'Prior_Term_Recent_Claims';
    private static final String FLAG_MULTIPLE = 'Prior_Term_Multiple_Claims';

    /**
     * @description Processes Prior_Term_Claims_Related_Risk__c flags for a list of policies.
     * @param scope List of policies to evaluate. Must include VRNA__Prior_Expired_Policy__c
     *              and Prior_Term_Claims_Related_Risk__c.
     * @param policiesToUpdate Map of policies pending update — mutated in place.
     * @return The same map for fluent chaining.
     */
    public static Map<Id, VRNA__Policy__c> processPriorTermClaims(
        List<VRNA__Policy__c> scope,
        Map<Id, VRNA__Policy__c> policiesToUpdate
    ) {
        if (scope == null || scope.isEmpty()) {
            return policiesToUpdate;
        }

        Set<Id> priorPolicyIds = new Set<Id>();
        for (VRNA__Policy__c policy : scope) {
            if (policy.VRNA__Prior_Expired_Policy__c != null) {
                priorPolicyIds.add(policy.VRNA__Prior_Expired_Policy__c);
            }
        }
        if (priorPolicyIds.isEmpty()) {
            return policiesToUpdate;
        }

        Map<Id, VRNA__Policy__c> priorPolicies = new Map<Id, VRNA__Policy__c>(
            [
                SELECT Id, Claims_Related_Risk__c
                FROM VRNA__Policy__c
                WHERE Id IN :priorPolicyIds
            ]
        );

        for (VRNA__Policy__c policy : scope) {
            if (policy.VRNA__Prior_Expired_Policy__c == null) {
                continue;
            }
            VRNA__Policy__c prior = priorPolicies.get(policy.VRNA__Prior_Expired_Policy__c);
            if (prior == null) {
                continue;
            }

            Set<String> priorFlags = new Set<String>();
            if (!String.isBlank(prior.Claims_Related_Risk__c)) {
                priorFlags.addAll(prior.Claims_Related_Risk__c.split(';'));
            }

            // Existing flags on the policy — preserve user-driven values like
            // Prior_Term_High_Severity and Prior_Term_Open_Unresolved_Claims
            Set<String> newFlags = new Set<String>();
            if (!String.isBlank(policy.Prior_Term_Claims_Related_Risk__c)) {
                newFlags.addAll(policy.Prior_Term_Claims_Related_Risk__c.split(';'));
            }

            // Set-only — never clear automated flags (factual record of prior-term state)
            if (priorFlags.contains('Recent_Claims_Filed')) {
                newFlags.add(FLAG_RECENT);
            }
            if (priorFlags.contains('Multiple_Claims')) {
                newFlags.add(FLAG_MULTIPLE);
            }

            if (RI_PolicyRiskFlagging.isNotEqual(newFlags, policy.Prior_Term_Claims_Related_Risk__c)) {
                List<String> sorted = new List<String>(newFlags);
                sorted.sort();
                VRNA__Policy__c updated = RI_PolicyRiskFlagging.getOrCreateUpdatedPolicy(policy.Id, policiesToUpdate);
                updated.Prior_Term_Claims_Related_Risk__c = String.join(sorted, ';');
            }
        }

        return policiesToUpdate;
    }
}
