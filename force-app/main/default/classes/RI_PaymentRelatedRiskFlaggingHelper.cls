/**
 * @description Helper class for payment-related risk flagging
 */
public with sharing class RI_PaymentRelatedRiskFlaggingHelper {
    /**
     * @description DTO to hold risk evaluation context for a policy
     */
    private class RiskEvaluationContext {
        public Decimal premiumIncrease;
        public Id priorPolicyId;
        public Map<Id, Boolean> priorPolicyHasPCH;

        /**
         * @description Constructor for RiskEvaluationContext
         * @param premiumIncrease Premium increase percentage
         * @param priorPolicyId ID of the prior policy
         * @param priorPolicyHasPCH Map indicating if the prior policy has PCH records
         */
        public RiskEvaluationContext(Decimal premiumIncrease, Id priorPolicyId, Map<Id, Boolean> priorPolicyHasPCH) {
            this.premiumIncrease = premiumIncrease;
            this.priorPolicyId = priorPolicyId;
            this.priorPolicyHasPCH = priorPolicyHasPCH;
        }
    }
    /**
     * @description Fetches prior policies with required fields
     * @param priorPolicyIds IDs of prior policies to fetch
     * @return Map of policy IDs to policy records
     */
    public static Map<Id, VRNA__Policy__c> fetchPriorPolicies(List<Id> priorPolicyIds) {
        if (!Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
            return new Map<Id, VRNA__Policy__c>();
        } else {
            return new Map<Id, VRNA__Policy__c>(
                [
                    SELECT Id, VRNA__Current_Annual_Premium__c, Payment_Related_Risk__c
                    FROM VRNA__Policy__c
                    WHERE Id IN :priorPolicyIds
                ]
            );
        }
    }

    /**
     * @description Fetches Policy Change History records for given policies
     * @param policyIds Set of policy IDs
     * @return Map of policy IDs to boolean indicating if PCH exists
     */
    public static Map<Id, Boolean> fetchPCHRecords(Set<Id> policyIds) {
        Map<Id, Boolean> policyHasPCH = new Map<Id, Boolean>();
        if (!Schema.sObjectType.VRNA__Change_Request_Endorsement__c.isAccessible()) {
            return policyHasPCH;
        } else {
            for (VRNA__Change_Request_Endorsement__c pch : [
                SELECT VRNA__Policy__c
                FROM VRNA__Change_Request_Endorsement__c
                WHERE
                    VRNA__Policy__c IN :policyIds
                    AND VRNA__Type__c = 'Endorsement'
                    AND VRNA__Status__c = 'Finished'
                    AND VRNA__Is_Pushed__c = TRUE
            ]) {
                policyHasPCH.put(pch.VRNA__Policy__c, true);
            }
        }

        return policyHasPCH;
    }

    /**
     * @description Updates payment-related risk flags on policies
     * @param currentPolicies List of current policies
     * @param priorPoliciesMap Map of prior policies
     * @param priorPolicyHasPCH Map indicating if prior policies have PCH records
     */
    public static void updatePaymentRelatedRiskFlags(
        List<VRNA__Policy__c> currentPolicies,
        Map<Id, VRNA__Policy__c> priorPoliciesMap,
        Map<Id, Boolean> priorPolicyHasPCH
    ) {
        List<VRNA__Policy__c> policiesToUpdate = new List<VRNA__Policy__c>();
        if (!Schema.sObjectType.VRNA__Policy__c.isUpdateable()) {
            return;
        } else {
            for (VRNA__Policy__c policy : currentPolicies) {
                VRNA__Policy__c priorPolicy = priorPoliciesMap.get(policy.VRNA__Prior_Expired_Policy__c);
                if (priorPolicy == null || priorPolicy.VRNA__Current_Annual_Premium__c == null) {
                    continue;
                }

                String newFlags = getSortedRiskFlags(
                    evaluatePaymentRelatedRiskFlags(policy, priorPolicy, priorPolicyHasPCH)
                );
                String existingFlags = getSortedRiskFlags(priorPolicy.Payment_Related_Risk__c);

                if (newFlags != existingFlags) {
                    VRNA__Policy__c updatedPolicy = new VRNA__Policy__c(
                        Id = priorPolicy.Id,
                        Payment_Related_Risk__c = newFlags
                    );
                    policiesToUpdate.add(updatedPolicy);
                }
            }

            if (!policiesToUpdate.isEmpty()) {
                update policiesToUpdate;
            }
        }
    }

    /**
     * @description Sorts risk flags and returns them as a string
     * @param riskFlags Risk flags to sort
     * @return Sorted risk flags as a string
     */
    private static String getSortedRiskFlags(Object riskFlags) {
        List<String> flags;

        if (riskFlags != null && riskFlags instanceof String) {
            flags = ((String) riskFlags).split(';');
        } else if (riskFlags != null && riskFlags instanceof List<String>) {
            flags = (List<String>) riskFlags;
        } else if (riskFlags != null && riskFlags instanceof Set<String>) {
            flags = new List<String>((Set<String>) riskFlags);
        } else {
            flags = new List<String>();
        }

        flags.sort();
        return String.join(flags, ';');
    }

    /**
     * @description Evaluates payment-related risk flags for a policy
     * @param policy Current policy
     * @param priorPolicy Prior policy
     * @param priorPolicyHasPCH Map indicating if prior policies have PCH records
     * @return Set of risk flags
     */
    private static Set<String> evaluatePaymentRelatedRiskFlags(
        VRNA__Policy__c policy,
        VRNA__Policy__c priorPolicy,
        Map<Id, Boolean> priorPolicyHasPCH
    ) {
        Set<String> riskFlags = new Set<String>();

        // Maintain existing risk flags
        if (priorPolicy.Payment_Related_Risk__c != null) {
            riskFlags.addAll(priorPolicy.Payment_Related_Risk__c.split(';'));
        }

        // Calculate premium increase percentage
        Decimal premiumIncrease = 0;
        if (priorPolicy.VRNA__Current_Annual_Premium__c > 0) {
            premiumIncrease =
                ((policy.VRNA__Initial_Premium_Amount__c - priorPolicy.VRNA__Current_Annual_Premium__c) /
                priorPolicy.VRNA__Current_Annual_Premium__c) * 100;
        }
        // Add risk flags based on conditions
        RiskEvaluationContext context = new RiskEvaluationContext(premiumIncrease, priorPolicy.Id, priorPolicyHasPCH);
        addPremiumIncreaseRiskFlags(riskFlags, context);

        return riskFlags;
    }

    /**
     * @description Adds premium-related risk flags based on premium increase percentage
     * @param riskFlags Set to populate with flags
     * @param context Risk evaluation context
     */
    private static void addPremiumIncreaseRiskFlags(Set<String> riskFlags, RiskEvaluationContext context) {
        // Always clean existing related flags first
        riskFlags.removeAll(
            new Set<String>{
                'Premium_Increase_0_to_14',
                'Premium_Increase_15_to_24',
                'Premium_Increase_Greater_Than_25',
                'Premium_Increase_Without_Endorsement'
            }
        );

        if (context.premiumIncrease > 0 && context.premiumIncrease < 15) {
            riskFlags.add('Premium_Increase_0_to_14');
        } else if (context.premiumIncrease >= 15 && context.premiumIncrease < 25) {
            riskFlags.add('Premium_Increase_15_to_24');

            if (!context.priorPolicyHasPCH.containsKey(context.priorPolicyId)) {
                riskFlags.add('Premium_Increase_Without_Endorsement');
            }
        } else if (context.premiumIncrease >= 25) {
            riskFlags.add('Premium_Increase_Greater_Than_25');

            if (!context.priorPolicyHasPCH.containsKey(context.priorPolicyId)) {
                riskFlags.add('Premium_Increase_Without_Endorsement');
            }
        }
    }
}
