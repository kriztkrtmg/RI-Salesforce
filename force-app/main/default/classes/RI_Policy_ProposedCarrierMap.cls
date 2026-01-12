/**
 * @description       : Handles the mapping of Won Proposed Carrier to Policy
 * @author            : Binod Mishra
 * @group             :
 * @last modified on  : 12-15-2025
 * @last modified by  : Ranjan Koirala
 **/
public with sharing class RI_Policy_ProposedCarrierMap {
    public static String markWonProposedCarrier = 'Please mark one of the proposed carriers as "Won"';

    private static final Set<String> PROSPECTIVE_RECORD_TYPES = new Set<String>{ 'Prospective_PL', 'Prospective_P_C' };

    /**
     * @description Handles the mapping of Won Proposed Carrier to Policy
     * @param newPolicies List of new policies
     * @param oldPolicyMap Map of old policies
     */
    public static void handleCarrierAndPremium(
        List<VRNA__Policy__c> newPolicies,
        Map<Id, VRNA__Policy__c> oldPolicyMap
    ) {
        if (!Schema.sObjectType.Proposed_Carrier__c.isAccessible()) {
            return;
        }

        Set<Id> prospectiveRecordTypeIds = getProspectiveRecordTypeIds();
        Map<Id, VRNA__Policy__c> policiesToCheck = getPoliciesToCheck(
            newPolicies,
            oldPolicyMap,
            prospectiveRecordTypeIds
        );

        if (policiesToCheck.isEmpty()) {
            return;
        }

        Map<Id, Proposed_Carrier__c> policiesWithWonCarrier = getWonCarriersByPolicyId(policiesToCheck.keySet());
        applyCarrierDataToPolicies(policiesToCheck, policiesWithWonCarrier);
    }

    /**
     * @description Gets the set of prospective record type IDs from cache
     * @return Set of Record Type IDs for prospective policies
     */
    private static Set<Id> getProspectiveRecordTypeIds() {
        Set<Id> recordTypeIds = new Set<Id>();
        Map<Id, RecordType> allPolicyRecordTypes = UTILS_RecordTypeCache.getRecordTypesById('VRNA__Policy__c');

        for (Id rtId : allPolicyRecordTypes.keySet()) {
            RecordType rt = allPolicyRecordTypes.get(rtId);
            if (PROSPECTIVE_RECORD_TYPES.contains(rt.DeveloperName)) {
                recordTypeIds.add(rt.Id);
            }
        }
        return recordTypeIds;
    }

    /**
     * @description Filters policies transitioning to Pending status with prospective record types
     * @param newPolicies List of new policies
     * @param oldPolicyMap Map of old policies
     * @param prospectiveRecordTypeIds Set of valid record type IDs
     * @return Map of policies that need carrier validation
     */
    private static Map<Id, VRNA__Policy__c> getPoliciesToCheck(
        List<VRNA__Policy__c> newPolicies,
        Map<Id, VRNA__Policy__c> oldPolicyMap,
        Set<Id> prospectiveRecordTypeIds
    ) {
        Map<Id, VRNA__Policy__c> policiesToCheck = new Map<Id, VRNA__Policy__c>();

        for (VRNA__Policy__c policy : newPolicies) {
            if (isPendingStatusChange(policy, oldPolicyMap) && prospectiveRecordTypeIds.contains(policy.RecordTypeId)) {
                policiesToCheck.put(policy.Id, policy);
            }
        }
        return policiesToCheck;
    }

    /**
     * @description Checks if policy is transitioning to Pending status
     * @param policy Current policy record
     * @param oldPolicyMap Map of old policy records
     * @return True if status changed to Pending
     */
    private static Boolean isPendingStatusChange(VRNA__Policy__c policy, Map<Id, VRNA__Policy__c> oldPolicyMap) {
        VRNA__Policy__c oldPolicy = oldPolicyMap.get(policy.Id);
        return policy.VRNA__Status__c != oldPolicy.VRNA__Status__c && policy.VRNA__Status__c == 'Pending';
    }

    /**
     * @description Queries Won proposed carriers for the given policy IDs
     * @param policyIds Set of policy IDs to check
     * @return Map of Won carriers keyed by Policy ID
     */
    private static Map<Id, Proposed_Carrier__c> getWonCarriersByPolicyId(Set<Id> policyIds) {
        Map<Id, Proposed_Carrier__c> wonCarrierMap = new Map<Id, Proposed_Carrier__c>();

        for (Proposed_Carrier__c wonPC : [
            SELECT Id, Policy__c, Carrier_Name__c, Premium__c, Status__c
            FROM Proposed_Carrier__c
            WHERE Policy__c IN :policyIds AND Status__c = 'Won'
        ]) {
            wonCarrierMap.put(wonPC.Policy__c, wonPC);
        }
        return wonCarrierMap;
    }

    /**
     * @description Applies carrier data to policies or adds validation error
     * @param policiesToCheck Map of policies requiring carrier validation
     * @param policiesWithWonCarrier Map of won carriers by policy ID
     */
    private static void applyCarrierDataToPolicies(
        Map<Id, VRNA__Policy__c> policiesToCheck,
        Map<Id, Proposed_Carrier__c> policiesWithWonCarrier
    ) {
        for (VRNA__Policy__c policy : policiesToCheck.values()) {
            Proposed_Carrier__c wonCarrier = policiesWithWonCarrier.get(policy.Id);

            if (wonCarrier != null) {
                policy.VRNA__Issuing_Carrier__c = wonCarrier.Carrier_Name__c;
                policy.VRNA__Initial_Premium_Amount__c = wonCarrier.Premium__c;
            }
            // } else {
            //     policy.addError(markWonProposedCarrier);
            // }
        }
    }
}
