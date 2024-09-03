@SuppressWarnings('PMD.CognitiveComplexity')
public with sharing class RI_ProposedCarrier {
	public static String wonErrorMessage = 'This policy already has a Proposed Carrier with a Won status. Only one is allowed.';
	public static String proposalPolicyErrorMessage = 'You need at least one Proposed Carrier with status either "Proposed to Insured" or "Won" to update policy status to Proposal';

	public static void execute(List<Proposed_Carrier__c> previous, List<Proposed_Carrier__c> current) {
		if (Trigger.isBefore) {
			if (Trigger.isInsert) {
				handleRecordBeforeInsert(current);
			} else if (Trigger.isUpdate) {
				handleRecordBeforeUpdate(previous, current);
			}
		}
	}

	private static void handleRecordBeforeInsert(List<Proposed_Carrier__c> newPC) {
		Set<Id> policyIdsToCheck = new Set<Id>();
		List<Proposed_Carrier__c> wonPC = new List<Proposed_Carrier__c>();

		for (Proposed_Carrier__c pc : newPC) {
			if (pc.Policy__c != null && pc.Status__c == 'Won') {
				policyIdsToCheck.add(pc.Policy__c);
				wonPC.add(pc);
			}
		}

		if (!policyIdsToCheck.isEmpty()) {
			validateOneWonRecordPerPolicy(policyIdsToCheck, wonPC);
		}
	}

	private static void handleRecordBeforeUpdate(List<Proposed_Carrier__c> history, List<Proposed_Carrier__c> newPC) {
		Set<Id> policyIdsToCheck = new Set<Id>();
		List<Proposed_Carrier__c> wonPC = new List<Proposed_Carrier__c>();
		Map<Id, Proposed_Carrier__c> oldPCMap = new Map<Id, Proposed_Carrier__c>(history);

		for (Proposed_Carrier__c pc : newPC) {
			Proposed_Carrier__c oldPC = oldPCMap.get(pc.Id);
			if (pc.Status__c == 'Won' && pc.Status__c != oldPC.Status__c) {
				policyIdsToCheck.add(pc.Policy__c);
				wonPC.add(pc);
			}
		}

		if (!policyIdsToCheck.isEmpty()) {
			validateOneWonRecordPerPolicy(policyIdsToCheck, wonPC);
		}
	}

	private static void validateOneWonRecordPerPolicy(Set<Id> policyIdsToCheck, List<Proposed_Carrier__c> wonPC) {
		Set<Id> wonPolicyIds = new Set<Id>();
		for (Proposed_Carrier__c existingWonPC : [
			SELECT Policy__c
			FROM Proposed_Carrier__c
			WHERE Policy__c IN :policyIdsToCheck AND Status__c = 'Won'
		]) {
			wonPolicyIds.add(existingWonPC.Policy__c);
		}

		if (!wonPolicyIds.isEmpty()) {
			for (Proposed_Carrier__c wpc : wonPC) {
				if (wonPolicyIds.contains(wpc.Policy__c)) {
					wpc.addError(wonErrorMessage);
				}
			}
		}
	}

	public static void handleProposalPolicy(List<VRNA__Policy__c> newPolicies, Map<Id, VRNA__Policy__c> oldPolicyMap) {
		/*
         	To update the policy into proposal stage,
			there must be at least one proposed carrier whose status is either
			"Proposed to Insured" or "Won".
		*/
		Set<Id> policyIdsToCheck = new Set<Id>();
		List<VRNA__Policy__c> proposalPolicies = new List<VRNA__Policy__c>();
		for (VRNA__Policy__c policy : newPolicies) {
			VRNA__Policy__c oldPolicy = oldPolicyMap.get(policy.Id);
			if (policy.VRNA__Status__c != oldPolicy.VRNA__Status__c && policy.VRNA__Status__c == 'Proposal') {
				policyIdsToCheck.add(policy.Id);
				proposalPolicies.add(policy);
			}
		}

		if (!policyIdsToCheck.isEmpty()) {
			List<AggregateResult> results = [
				SELECT Policy__c
				FROM Proposed_Carrier__c
				WHERE Policy__c IN :policyIdsToCheck AND Status__c IN ('Won', 'Proposed to Insured')
				GROUP BY Policy__c
			];

			Set<Id> policiesValidForProposalStage = new Set<Id>();
			for (AggregateResult result : results) {
				policiesValidForProposalStage.add((Id) result.get('Policy__c'));
			}

			for (VRNA__Policy__c policy : proposalPolicies) {
				if (!policiesValidForProposalStage.contains(policy.Id)) {
					policy.addError(proposalPolicyErrorMessage);
				}
			}
		}
	}
}
