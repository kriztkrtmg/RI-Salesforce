/**
 * @description Helper class for carrier-related risk flagging
 */
public with sharing class RI_CarrierRelatedRiskFlaggingHelper {
    /**
     * @description Processes carrier-related risk flags for a list of policies
     * @param scope List of policies to evaluate
     * @param policiesToUpdate Map of policies to update
     * @return Map of policies to update
     */
    public static Map<Id, VRNA__Policy__c> processCarrierRelatedRiskFlags(
        List<VRNA__Policy__c> scope,
        Map<Id, VRNA__Policy__c> policiesToUpdate
    ) {
        if (scope == null || scope.isEmpty()) {
            return policiesToUpdate;
        }

        for (VRNA__Policy__c policy : scope) {
            Set<String> newFlags = evaluateCarrierRelatedRiskFlags(policy);
            String existingFlags = policy.Carrier_Related_Risk__c;

            if (RI_PolicyRiskFlagging.isNotEqual(newFlags, existingFlags)) {
                List<String> newRiskFlags = new List<String>(newFlags);
                newRiskFlags.sort();
                String newSortedRiskFlags = String.join(newRiskFlags, ';');

                VRNA__Policy__c updatedPolicy = RI_PolicyRiskFlagging.getOrCreateUpdatedPolicy(
                    policy.Id,
                    policiesToUpdate
                );
                updatedPolicy.Carrier_Related_Risk__c = newSortedRiskFlags;
            }
        }

        return policiesToUpdate;
    }

    /**
     * @description Evaluates carrier-related risk flags for a policy
     * @param policy Policy to evaluate
     * @return Set of risk flags
     */
    private static Set<String> evaluateCarrierRelatedRiskFlags(VRNA__Policy__c policy) {
        Set<String> riskFlags = new Set<String>();

        // If policy is null, return empty set
        if (policy == null) {
            return riskFlags;
        }

        // Maintain existing risk flags
        if (!String.isBlank(policy.Carrier_Related_Risk__c)) {
            riskFlags.addAll(policy.Carrier_Related_Risk__c.split(';'));
        }

        // Flag or unflag 'Excess_and_Surplus' — DISABLED, picklist value retired.
        // Existing records carrying this value will be patched manually by data team.
        // if (policy.Billed_Via_Broker__c) {
        //     riskFlags.add('Excess_and_Surplus');
        // } else {
        //     riskFlags.remove('Excess_and_Surplus');
        // }
        // riskFlags.remove('Excess_and_Surplus');

        // Flag or unflag 'Previously_Remarketed_Policy'
        // Set when prior expired policy is a Rewrite AND issuing carrier differs from prior.
        Boolean priorIsRewrite =
            policy.VRNA__Prior_Expired_Policy__c != null &&
            policy.VRNA__Prior_Expired_Policy__r.VRNA__Agency_Business_Type__c == 'Rewrite';
        Boolean carriersDiffer =
            policy.VRNA__Prior_Expired_Policy__c != null &&
            policy.VRNA__Issuing_Carrier__c != policy.VRNA__Prior_Expired_Policy__r.VRNA__Issuing_Carrier__c;
        if (priorIsRewrite && carriersDiffer) {
            riskFlags.add('Previously_Remarketed_Policy');
        } else {
            riskFlags.remove('Previously_Remarketed_Policy');
        }

        // Flag or unflag 'Lapsed_Policy_History'
        // Set when the gap between prior policy's expiration and current effective date exceeds 30 days.
        Boolean lapseExceeds30 =
            policy.VRNA__Prior_Expired_Policy__c != null &&
            policy.VRNA__Prior_Expired_Policy__r.VRNA__Expiration_Date__c != null &&
            policy.VRNA__Effective_Date__c != null &&
            policy.VRNA__Prior_Expired_Policy__r.VRNA__Expiration_Date__c.daysBetween(policy.VRNA__Effective_Date__c) >
            30;
        if (lapseExceeds30) {
            riskFlags.add('Lapsed_Policy_History');
        } else {
            riskFlags.remove('Lapsed_Policy_History');
        }

        return riskFlags;
    }
}
