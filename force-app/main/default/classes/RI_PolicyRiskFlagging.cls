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

		updatePaymentRelatedRiskFlags(currentPolicies, priorPoliciesMap, priorPolicyHasPCH);
	}

	public static void evaluateAndFlagClaimsRelatedRisk(List<VRNA__Claims__c> currentClaims) {
		Set<Id> policyIds = new Set<Id>();
		for (VRNA__Claims__c claims : currentClaims) {
			policyIds.add(claims.VRNA__Policy__c);
		}

		if (policyIds.isEmpty()) {
			return;
		}

		Map<Id, List<VRNA__Claims__c>> policiesToAllRelatedClaims = fetchPoliciesToAllRelatedClaims(policyIds);
		Map<Id, VRNA__Policy__c> policiesMap = fetchClaimsRelatedPolicies(policiesToAllRelatedClaims.keySet());
		updateClaimsRelatedRiskFlags(policiesToAllRelatedClaims, policiesMap);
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

	private static Map<Id, List<VRNA__Claims__c>> fetchPoliciesToAllRelatedClaims(Set<Id> policyIds) {
		Map<Id, List<VRNA__Claims__c>> policiesToAllRelatedClaims = new Map<Id, List<VRNA__Claims__c>>();

		for (VRNA__Claims__c claim : [
			SELECT Id, VRNA__Policy__c, VRNA__Status__c
			FROM VRNA__Claims__c
			WHERE VRNA__Policy__c IN :policyIds
		]) {
			if (!policiesToAllRelatedClaims.containsKey(claim.VRNA__Policy__c)) {
				policiesToAllRelatedClaims.put(claim.VRNA__Policy__c, new List<VRNA__Claims__c>());
			}
			policiesToAllRelatedClaims.get(claim.VRNA__Policy__c).add(claim);
		}

		return policiesToAllRelatedClaims;
	}

	private static Map<Id, VRNA__Policy__c> fetchClaimsRelatedPolicies(Set<Id> policyIds) {
		return new Map<Id, VRNA__Policy__c>(
			[
				SELECT Id, Claims_Related_Risk__c
				FROM VRNA__Policy__c
				WHERE Id IN :policyIds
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

	private static void updatePaymentRelatedRiskFlags(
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

			Set<String> riskFlags = evaluatePaymentRelatedRiskFlags(policy, priorPolicy, priorPolicyHasPCH);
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

	private static Set<String> evaluatePaymentRelatedRiskFlags(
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

	private static void updateClaimsRelatedRiskFlags(
		Map<Id, List<VRNA__Claims__c>> policiesToAllRelatedClaims,
		Map<Id, VRNA__Policy__c> policiesMap
	) {
		List<VRNA__Policy__c> policiesToUpdate = new List<VRNA__Policy__c>();

		for (VRNA__Policy__c policy : policiesMap.values()) {
			Set<String> riskFlags = evaluateClaimsRelatedRiskFlags(policy);
			String newRiskFlags = String.join(riskFlags, ';');

			if (newRiskFlags != policy.Claims_Related_Risk__c) {
				policy.Claims_Related_Risk__c = newRiskFlags;
				policiesToUpdate.add(policy);
			}
		}

		if (!policiesToUpdate.isEmpty()) {
			update policiesToUpdate;
		}
	}

	private static Set<String> evaluateClaimsRelatedRiskFlags(VRNA__Policy__c policy) {
		Set<String> riskFlags = new Set<String>();

		if (policy.Claims_Related_Risk__c != null) {
			riskFlags.addAll(policy.Claims_Related_Risk__c.split(';'));
		}

		riskFlags.add('Recent_Claims_Filed');

		return riskFlags;
	}
}
