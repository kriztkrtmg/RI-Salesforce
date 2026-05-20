/**
 * @description Helper class for coverage-related risk flagging
 */
public with sharing class RI_CoverageRelatedRiskFlaggingHelper {
    private static final Set<String> UMBRELLA_POLICY_TYPES = new Set<String>{
        'Personal Umbrella',
        'Commercial Umbrella'
    };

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

        Set<Id> accountIds = new Set<Id>();
        for (VRNA__Policy__c policy : scope) {
            if (policy.VRNA__Account__c != null) {
                accountIds.add(policy.VRNA__Account__c);
            }
        }

        Set<Id> accountsWithUmbrella = getAccountsWithActiveUmbrella(accountIds);
        Set<Id> accountsWithPackageParent = getAccountsWithPackageParent(accountIds);

        for (VRNA__Policy__c policy : scope) {
            Set<String> newFlags = evaluateCoverageRelatedRiskFlags(
                policy,
                accountsWithUmbrella,
                accountsWithPackageParent
            );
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
     * @description Returns the set of Account Ids that have at least one active
     * policy with VRNA__Policy_Type__c = 'Personal Umbrella' or 'Commercial Umbrella'.
     *
     * @param accountIds Set of account IDs to evaluate
     * @return Set of account IDs that have active umbrella coverage
     */
    private static Set<Id> getAccountsWithActiveUmbrella(Set<Id> accountIds) {
        Set<Id> result = new Set<Id>();
        if (accountIds == null || accountIds.isEmpty()) {
            return result;
        }

        for (VRNA__Policy__c policy : [
            SELECT VRNA__Account__c
            FROM VRNA__Policy__c
            WHERE
                VRNA__Account__c IN :accountIds
                AND VRNA__Policy_Type__c IN :UMBRELLA_POLICY_TYPES
                AND Active_Policy__c = TRUE
        ]) {
            if (policy.VRNA__Account__c != null) {
                result.add(policy.VRNA__Account__c);
            }
        }
        return result;
    }

    /**
     * @description Returns the set of Account Ids that have at least one ACTIVE policy with
     * VRNA__Package_Type__c = 'Package Parent'. Drives the No_Bundled_Policies flag.
     * Expired/cancelled Package Parent policies are ignored — an account is only considered
     * "bundled" if it currently has an in-force Package Parent.
     *
     * @param accountIds Set of account IDs to evaluate
     * @return Set of account IDs that have at least one active Package Parent policy
     */
    private static Set<Id> getAccountsWithPackageParent(Set<Id> accountIds) {
        Set<Id> result = new Set<Id>();
        if (accountIds == null || accountIds.isEmpty()) {
            return result;
        }

        for (VRNA__Policy__c policy : [
            SELECT VRNA__Account__c
            FROM VRNA__Policy__c
            WHERE
                VRNA__Account__c IN :accountIds
                AND VRNA__Package_Type__c = 'Package Parent'
                AND Active_Policy__c = TRUE
        ]) {
            if (policy.VRNA__Account__c != null) {
                result.add(policy.VRNA__Account__c);
            }
        }
        return result;
    }

    /**
     * @description Evaluates coverage-related risk flags for a policy
     * @param policy Policy to evaluate
     * @param accountsWithUmbrella Set of account Ids that have an active umbrella policy
     * @param accountsWithPackageParent Set of account Ids that have at least one Package Parent policy
     * @return Set of risk flags
     */
    @TestVisible
    private static Set<String> evaluateCoverageRelatedRiskFlags(
        VRNA__Policy__c policy,
        Set<Id> accountsWithUmbrella,
        Set<Id> accountsWithPackageParent
    ) {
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

        // Flag or unflag 'No_Umbrella_Coverage'
        handleNoUmbrellaCoverageFlag(policy, accountsWithUmbrella, riskFlags);

        // Flag or unflag 'No_Bundled_Policies'
        handleNoBundledPoliciesFlag(policy, accountsWithPackageParent, riskFlags);

        return riskFlags;
    }

    /**
     * @description Handles the No_Umbrella_Coverage flag.
     * Set when the policy's Account has NO active policy with
     * VRNA__Policy_Type__c = 'Personal Umbrella' or 'Commercial Umbrella'.
     *
     * @param policy Policy to evaluate
     * @param accountsWithUmbrella Set of account Ids that have active umbrella coverage
     * @param riskFlags Set of risk flags to update
     */
    private static void handleNoUmbrellaCoverageFlag(
        VRNA__Policy__c policy,
        Set<Id> accountsWithUmbrella,
        Set<String> riskFlags
    ) {
        Boolean accountHasUmbrella =
            policy.VRNA__Account__c != null && accountsWithUmbrella.contains(policy.VRNA__Account__c);

        if (accountHasUmbrella) {
            riskFlags.remove('No_Umbrella_Coverage');
        } else {
            riskFlags.add('No_Umbrella_Coverage');
        }
    }

    /**
     * @description Handles the No_Bundled_Policies flag.
     * Set on an ACTIVE policy when its Account has no active Package Parent policy.
     * Inactive (expired/cancelled) policies are skipped entirely — any stale flag is cleared
     * so the flag only ever lives on currently-in-force records.
     *
     * @param policy Policy to evaluate
     * @param accountsWithPackageParent Set of account Ids that have at least one active Package Parent policy
     * @param riskFlags Set of risk flags to update
     */
    private static void handleNoBundledPoliciesFlag(
        VRNA__Policy__c policy,
        Set<Id> accountsWithPackageParent,
        Set<String> riskFlags
    ) {
        if (policy.Active_Policy__c != true) {
            riskFlags.remove('No_Bundled_Policies');
            return;
        }

        Boolean accountHasPackageParent =
            policy.VRNA__Account__c != null && accountsWithPackageParent.contains(policy.VRNA__Account__c);

        if (accountHasPackageParent) {
            riskFlags.remove('No_Bundled_Policies');
        } else {
            riskFlags.add('No_Bundled_Policies');
        }
    }
}
