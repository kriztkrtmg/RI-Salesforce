@SuppressWarnings('PMD.CognitiveComplexity')
public with sharing class RI_Policy_ProposedCarrierMap {
	public static String markWonProposedCarrier = 'Please mark one of the proposed carriers as "Won"';

	public static void handleCarrierAndPremium(
		List<VRNA__Policy__c> newPolicies,
		Map<Id, VRNA__Policy__c> oldPolicyMap
	) {
		Set<Id> policyIdsToCheck = new Set<Id>();
		for (VRNA__Policy__c policy : newPolicies) {
			VRNA__Policy__c oldPolicy = oldPolicyMap.get(policy.Id);
			if (
				policy.VRNA__Status__c != oldPolicy.VRNA__Status__c &&
				(policy.VRNA__Status__c == 'Pending' ||
				policy.VRNA__Status__c == 'Written (Sold)')
			) {
				policyIdsToCheck.add(policy.Id);
			}
		}
		Map<Id, Proposed_Carrier__c> policiesWithWonCarrier = new Map<Id, Proposed_Carrier__c>();
		if (!policyIdsToCheck.isEmpty()) {
			for (Proposed_Carrier__c wonPC : [
				SELECT Id, Policy__c, Carrier_Name__c, Premium__c, Status__c
				FROM Proposed_Carrier__c
				WHERE Policy__c IN :policyIdsToCheck AND Status__c = 'Won'
			]) {
				policiesWithWonCarrier.put(wonPC.Policy__c, wonPC);
			}
		}

		for (VRNA__Policy__c policy : newPolicies) {
			if (policyIdsToCheck.contains(policy.Id)) {
				Proposed_Carrier__c pc = policiesWithWonCarrier.get(policy.Id);
				if (pc != null) {
					policy.VRNA__Issuing_Carrier__c = pc.Carrier_Name__c;
					policy.VRNA__Initial_Premium_Amount__c = pc.Premium__c;
				} else {
					policy.addError(markWonProposedCarrier);
				}
			}
		}
	}
}
