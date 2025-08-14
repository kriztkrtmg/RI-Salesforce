/**
 * @description Handles the mapping of Won Proposed Carrier to Policy
 * @author Binod Mishra
 * @date 2025-07-30
 */
@SuppressWarnings('PMD.CognitiveComplexity')
public with sharing class RI_Policy_ProposedCarrierMap {
    public static String markWonProposedCarrier = 'Please mark one of the proposed carriers as "Won"';

    /**
     * @description Handles the mapping of Won Proposed Carrier to Policy
     * @param newPolicies List of new policies
     * @param oldPolicyMap Map of old policies
     */
    public static void handleCarrierAndPremium(
        List<VRNA__Policy__c> newPolicies,
        Map<Id, VRNA__Policy__c> oldPolicyMap
    ) {
        if (!Schema.sObjectType.RecordType.isAccessible() || !Schema.sObjectType.Proposed_Carrier__c.isAccessible()) {
            return;
        }
        Map<Id, VRNA__Policy__c> policiesToCheck = new Map<Id, VRNA__Policy__c>();
        Set<String> policyRecordTypes = new Set<String>{ 'Prospective_PL', 'Prospective_P_C' };
        Map<Id, String> recordTypeIdMap = new Map<Id, String>();
        for (RecordType rt : [
            SELECT Id, DeveloperName
            FROM RecordType
            WHERE SObjectType = 'VRNA__Policy__c' AND DeveloperName IN :policyRecordTypes
        ]) {
            recordTypeIdMap.put(rt.Id, rt.DeveloperName);
        }
        for (VRNA__Policy__c policy : newPolicies) {
            VRNA__Policy__c oldPolicy = oldPolicyMap.get(policy.Id);
            if (
                policy.VRNA__Status__c != oldPolicy.VRNA__Status__c &&
                policy.VRNA__Status__c == 'Pending' &&
                recordTypeIdMap.containsKey(policy.RecordTypeId)
            ) {
                policiesToCheck.put(policy.Id, policy);
            }
        }
        Map<Id, Proposed_Carrier__c> policiesWithWonCarrier = new Map<Id, Proposed_Carrier__c>();
        if (!policiesToCheck.isEmpty()) {
            for (Proposed_Carrier__c wonPC : [
                SELECT Id, Policy__c, Carrier_Name__c, Premium__c, Status__c
                FROM Proposed_Carrier__c
                WHERE Policy__c IN :policiesToCheck.keySet() AND Status__c = 'Won'
            ]) {
                policiesWithWonCarrier.put(wonPC.Policy__c, wonPC);
            }
        }

        for (VRNA__Policy__c policy : policiesToCheck.values()) {
            if (policiesWithWonCarrier.containsKey(policy.Id)) {
                Proposed_Carrier__c pc = policiesWithWonCarrier.get(policy.Id);
                policy.VRNA__Issuing_Carrier__c = pc.Carrier_Name__c;
                policy.VRNA__Initial_Premium_Amount__c = pc.Premium__c;
            } else {
                policy.addError(markWonProposedCarrier);
            }
        }
    }
}
