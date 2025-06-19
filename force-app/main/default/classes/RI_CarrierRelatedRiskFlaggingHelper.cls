/**
 * @description Helper class for carrier-related risk flagging
 */
public with sharing class RI_CarrierRelatedRiskFlaggingHelper {
    /**
     * @description Updates carrier-related risk flags on policies
     * @param currentPolicies List of policies to evaluate
     */
    public static void updateCarrierRelatedRiskFlags(List<VRNA__Policy__c> currentPolicies) {
        if (!Schema.sObjectType.VRNA__Policy__c.isUpdateable()) {
            return;
        }

        List<VRNA__Policy__c> policiesToUpdate = new List<VRNA__Policy__c>();

        for (VRNA__Policy__c policy : currentPolicies) {
            List<String> newRiskFlags = new List<String>(evaluateCarrierRelatedRiskFlags(policy));
            newRiskFlags.sort();
            String newSortedRiskFlags = String.join(newRiskFlags, ';');

            List<String> existingRiskFlags = policy.Carrier_Related_Risk__c != null
                ? policy.Carrier_Related_Risk__c.split(';')
                : new List<String>();
            existingRiskFlags.sort();
            String existingSortedRiskFlags = String.join(existingRiskFlags, ';');

            if (newSortedRiskFlags != existingSortedRiskFlags) {
                VRNA__Policy__c updatedPolicy = new VRNA__Policy__c(
                    Id = policy.Id,
                    Carrier_Related_Risk__c = newSortedRiskFlags
                );
                policiesToUpdate.add(updatedPolicy);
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
    private static Set<String> evaluateCarrierRelatedRiskFlags(VRNA__Policy__c policy) {
        if (policy == null) {
            return new Set<String>();
        }

        Set<String> riskFlags = new Set<String>();

        // Maintain existing risk flags
        if (!String.isBlank(policy.Carrier_Related_Risk__c)) {
            riskFlags.addAll(policy.Carrier_Related_Risk__c.split(';'));
        }

        // Flag or unflag 'Excess_and_Surplus'
        if (policy.Billed_Via_Broker__c) {
            riskFlags.add('Excess_and_Surplus');
        } else {
            riskFlags.remove('Excess_and_Surplus');
        }

        return riskFlags;
    }
}
