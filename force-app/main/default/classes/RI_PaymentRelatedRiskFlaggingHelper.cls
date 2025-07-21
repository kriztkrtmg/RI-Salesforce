/**
 * @description Helper class for payment-related risk flagging
 */
public with sharing class RI_PaymentRelatedRiskFlaggingHelper {
    /**
     * @description Processes payment-related risk flags for a list of policies
     * @param scope List of policies to evaluate
     * @param policiesToUpdate Map of policies to update
     * @return Map of policies to update
     */
    public static Map<Id, VRNA__Policy__c> processPaymentRelatedRiskFlags(
        List<VRNA__Policy__c> scope,
        Map<Id, VRNA__Policy__c> policiesToUpdate
    ) {
        if (scope == null || scope.isEmpty()) {
            return policiesToUpdate;
        }

        Map<Id, VRNA__Policy__c> scopeFiltered = filterScope(scope);

        if (scopeFiltered.isEmpty()) {
            return policiesToUpdate;
        }

        Map<Id, Boolean> priorExpiredPolicyHasPCH = fetchPCHRecords(scopeFiltered.keySet());

        for (Id priorExpiredPolicyId : scopeFiltered.keySet()) {
            VRNA__Policy__c currentPolicy = scopeFiltered.get(priorExpiredPolicyId);
            Set<String> newFlags = evaluatePaymentRelatedRiskFlags(currentPolicy, priorExpiredPolicyHasPCH);
            String existingFlags = currentPolicy.Payment_Related_Risk__c;

            if (RI_PolicyRiskFlagging.isNotEqual(newFlags, existingFlags)) {
                List<String> newRiskFlags = new List<String>(newFlags);
                newRiskFlags.sort();
                String newSortedRiskFlags = String.join(newRiskFlags, ';');

                VRNA__Policy__c updatedPolicy = RI_PolicyRiskFlagging.getOrCreateUpdatedPolicy(
                    currentPolicy.Id,
                    policiesToUpdate
                );
                updatedPolicy.Payment_Related_Risk__c = newSortedRiskFlags;
            }
        }

        return policiesToUpdate;
    }

    /**
     * @description Filters the scope to only include policies that have superseding policies and current annual premium amounts
     * @param scope List of policies to filter
     * @return Map of policy IDs to policy records
     */
    private static Map<Id, VRNA__Policy__c> filterScope(List<VRNA__Policy__c> scope) {
        Map<Id, VRNA__Policy__c> scopeFiltered = new Map<Id, VRNA__Policy__c>();
        for (VRNA__Policy__c policy : scope) {
            if (
                policy.VRNA__Prior_Expired_Policy__c != null &&
                policy.VRNA__Initial_Premium_Amount__c != null &&
                (policy.VRNA__Prior_Expired_Policy__r.VRNA__Current_Annual_Premium__c != null ||
                policy.VRNA__Prior_Expired_Policy__r.VRNA__Annualized_Premium__c != null)
            ) {
                scopeFiltered.put(policy.VRNA__Prior_Expired_Policy__c, policy);
            }
        }
        return scopeFiltered;
    }

    /**
     * @description Fetches Policy Change History records for given policies
     * @param policyIds Set of policy IDs to check for PCH records
     * @return Map of policy IDs to boolean indicating if PCH exists
     */
    private static Map<Id, Boolean> fetchPCHRecords(Set<Id> policyIds) {
        Map<Id, Boolean> policyHasPCH = new Map<Id, Boolean>();

        if (Schema.sObjectType.VRNA__Change_Request_Endorsement__c.isAccessible()) {
            for (VRNA__Change_Request_Endorsement__c pch : [
                SELECT VRNA__Policy__c
                FROM VRNA__Change_Request_Endorsement__c
                WHERE
                    VRNA__Policy__c IN :policyIds
                    AND VRNA__Type__c = 'Endorsement'
                    AND VRNA__Status__c = 'Finished'
                    AND VRNA__Is_Pushed__c = TRUE
            ]) {
                if (!policyHasPCH.containsKey(pch.VRNA__Policy__c)) {
                    policyHasPCH.put(pch.VRNA__Policy__c, true);
                }
            }
        }

        return policyHasPCH;
    }

    /**
     * @description Evaluates the payment-related risk flags for a policy
     * @param currentPolicy Current policy
     * @param priorExpiredPolicyHasPCH Map indicating if prior expired policies have PCH records
     * @return Set of risk flags
     */
    private static Set<String> evaluatePaymentRelatedRiskFlags(
        VRNA__Policy__c currentPolicy,
        Map<Id, Boolean> priorExpiredPolicyHasPCH
    ) {
        Set<String> riskFlags = new Set<String>();

        // If policy is null, return empty set
        if (currentPolicy == null) {
            return riskFlags;
        }

        // Maintain existing risk flags
        if (!String.isBlank(currentPolicy.Payment_Related_Risk__c)) {
            riskFlags.addAll(currentPolicy.Payment_Related_Risk__c.split(';'));
        }

        // Remove old premium flags
        riskFlags.removeAll(
            new Set<String>{
                'Premium_Increase_0_to_14',
                'Premium_Increase_15_to_24',
                'Premium_Increase_Greater_Than_25',
                'Premium_Increase_Without_Endorsement'
            }
        );

        // Apply premium flags
        applyPremiumFlags(riskFlags, currentPolicy, priorExpiredPolicyHasPCH);

        return riskFlags;
    }

    /**
     * @description Applies premium flags to the risk flags
     * @param riskFlags Set of risk flags
     * @param currentPolicy Current policy
     * @param priorExpiredPolicyHasPCH Map indicating if prior expired policies have PCH records
     */
    private static void applyPremiumFlags(
        Set<String> riskFlags,
        VRNA__Policy__c currentPolicy,
        Map<Id, Boolean> priorExpiredPolicyHasPCH
    ) {
        Decimal premiumIncrease = calculatePremiumIncrease(currentPolicy);

        if (premiumIncrease > 0 && premiumIncrease < 15) {
            riskFlags.add('Premium_Increase_0_to_14');
        } else if (premiumIncrease >= 15 && premiumIncrease < 25) {
            riskFlags.add('Premium_Increase_15_to_24');
            addWithoutEndorsementIfRequired(riskFlags, currentPolicy, priorExpiredPolicyHasPCH);
        } else if (premiumIncrease >= 25) {
            riskFlags.add('Premium_Increase_Greater_Than_25');
            addWithoutEndorsementIfRequired(riskFlags, currentPolicy, priorExpiredPolicyHasPCH);
        }
    }

    /**
     * @description Calculates the premium increase percentage
     * @param currentPolicy Current policy
     * @return Decimal premium increase percentage
     */
    private static Decimal calculatePremiumIncrease(VRNA__Policy__c currentPolicy) {
        Decimal priorPremium = currentPolicy.VRNA__Prior_Expired_Policy__r.VRNA__Current_Annual_Premium__c;

        // Use Annualized_Premium__c as fallback if Current_Annual_Premium__c is null
        if (priorPremium == null || priorPremium == 0) {
            priorPremium = currentPolicy.VRNA__Prior_Expired_Policy__r.VRNA__Annualized_Premium__c;
        }

        if (priorPremium == null || priorPremium == 0) {
            return 0;
        }

        return ((currentPolicy.VRNA__Initial_Premium_Amount__c - priorPremium) / priorPremium) * 100;
    }

    /**
     * @description Adds the without endorsement flag if required
     * @param riskFlags Set of risk flags
     * @param currentPolicy Current policy
     * @param priorExpiredPolicyHasPCH Map indicating if prior expired policies have PCH records
     */
    private static void addWithoutEndorsementIfRequired(
        Set<String> riskFlags,
        VRNA__Policy__c currentPolicy,
        Map<Id, Boolean> priorExpiredPolicyHasPCH
    ) {
        if (!priorExpiredPolicyHasPCH.containsKey(currentPolicy.VRNA__Prior_Expired_Policy__c)) {
            riskFlags.add('Premium_Increase_Without_Endorsement');
        }
    }
}
