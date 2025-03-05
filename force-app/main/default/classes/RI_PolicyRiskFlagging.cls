@SuppressWarnings('PMD.ApexCRUDViolation')
public with sharing class RI_PolicyRiskFlagging {
	public static void evaluateAndFlagPaymentRelatedRisk(List<VRNA__Policy__c> currentPolicies) {
		Map<Id, Id> currentToPriorPolicyIds = new Map<Id, Id>();
		for (VRNA__Policy__c policy : currentPolicies) {
			if (policy.VRNA__Prior_Expired_Policy__c != null && policy.VRNA__Initial_Premium_Amount__c != null) {
				currentToPriorPolicyIds.put(policy.Id, policy.VRNA__Prior_Expired_Policy__c);
			}
		}

		if (currentToPriorPolicyIds.isEmpty()) {
			return;
		}

		Map<Id, VRNA__Policy__c> priorPoliciesMap = fetchPriorPolicies(currentToPriorPolicyIds.values());
		Map<Id, Boolean> priorPolicyHasPCH = fetchPCHRecords(priorPoliciesMap.keySet());

		updateRiskFlags(currentPolicies, priorPoliciesMap, priorPolicyHasPCH);
	}

	private static Map<Id, VRNA__Policy__c> fetchPriorPolicies(List<Id> priorPolicyIds) {
		return new Map<Id, VRNA__Policy__c>(
			[
				SELECT Id, VRNA__Current_Annual_Premium__c, Payment_Related_Risk__c
				FROM VRNA__Policy__c
				WHERE Id IN :priorPolicyIds
			]
		);
	}

	private static Map<Id, Boolean> fetchPCHRecords(Set<Id> policyIds) {
		Map<Id, Boolean> policyHasPCH = new Map<Id, Boolean>();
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

		return policyHasPCH;
	}

	private static void updateRiskFlags(
		List<VRNA__Policy__c> currentPolicies,
		Map<Id, VRNA__Policy__c> priorPoliciesMap,
		Map<Id, Boolean> priorPolicyHasPCH
	) {
		List<VRNA__Policy__c> policiesToUpdate = new List<VRNA__Policy__c>();

		for (VRNA__Policy__c policy : currentPolicies) {
			VRNA__Policy__c priorPolicy = priorPoliciesMap.get(policy.VRNA__Prior_Expired_Policy__c);
			if (priorPolicy == null || priorPolicy.VRNA__Current_Annual_Premium__c == null) {
				continue;
			}

			Set<String> riskFlags = evaluateRiskFlags(policy, priorPolicy, priorPolicyHasPCH);
			String newRiskFlags = String.join(riskFlags, ';');

			if (newRiskFlags != priorPolicy.Payment_Related_Risk__c) {
				priorPolicy.Payment_Related_Risk__c = newRiskFlags;
				policiesToUpdate.add(priorPolicy);
			}
		}

		if (!policiesToUpdate.isEmpty()) {
			update policiesToUpdate;
		}
	}

	private static Set<String> evaluateRiskFlags(
		VRNA__Policy__c policy,
		VRNA__Policy__c priorPolicy,
		Map<Id, Boolean> priorPolicyHasPCH
	) {
		Set<String> riskFlags = new Set<String>();

		if (priorPolicy.Payment_Related_Risk__c != null) {
			riskFlags.addAll(priorPolicy.Payment_Related_Risk__c.split(';'));
		}

		Decimal premiumIncrease = 0;
		if (priorPolicy.VRNA__Current_Annual_Premium__c > 0) {
			premiumIncrease =
				((policy.VRNA__Initial_Premium_Amount__c - priorPolicy.VRNA__Current_Annual_Premium__c) /
				priorPolicy.VRNA__Current_Annual_Premium__c) * 100;
		}

		if (premiumIncrease >= 25) {
			riskFlags.add('Premium_Increase_Greater_Than_25');
		}

		if (premiumIncrease >= 15 && !priorPolicyHasPCH.containsKey(priorPolicy.Id)) {
			riskFlags.add('Premium_Increase_Without_Endorsement');
		}

		return riskFlags;
	}
}
