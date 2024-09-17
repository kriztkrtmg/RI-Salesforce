@SuppressWarnings('PMD.EmptyStatementBlock, PMD.CognitiveComplexity')
public with sharing class RI_Policy {
	interface HandleTrigger {
		void handle(VRNA__Policy__c[] history, VRNA__Policy__c[] current);
	}

	static Map<String, Type> handlerMap = new Map<String, Type>{
		'BEFORE_INSERT' => BeforeInsert.class,
		'AFTER_INSERT' => AfterInsert.class,
		'BEFORE_UPDATE' => BeforeUpdate.class,
		'AFTER_UPDATE' => AfterUpdate.class
	};

	public static void execute(VRNA__Policy__c[] history, VRNA__Policy__c[] current) {
		String key =
			(Trigger.isBefore ? 'BEFORE_' : 'AFTER_') +
			(Trigger.isInsert ? 'INSERT' : Trigger.isUpdate ? 'UPDATE' : Trigger.isDelete ? 'DELETE' : 'UNDELETE');

		if (handlerMap.containsKey(key)) {
			((HandleTrigger) (handlerMap.get(key).newInstance())).handle(history, current);
		}
	}

	public with sharing class BeforeInsert implements HandleTrigger {
		public void handle(VRNA__Policy__c[] history, VRNA__Policy__c[] current) {
			RI_Policy_UpdateDuplicateIdentifier.handleDuplicateIdentifier(current);
		}
	}

	public with sharing class AfterInsert implements HandleTrigger {
		public void handle(VRNA__Policy__c[] history, VRNA__Policy__c[] current) {
			if (!Test.isRunningTest()) {
				RI_PolicyShare_Helper.sharePoliciesWithAgencyMembers(current);
			}
			RI_PolicyShare_Helper.sharePolicyRecordWithAccountOwner(current);
		}
	}

	public with sharing class BeforeUpdate implements HandleTrigger {
		public void handle(VRNA__Policy__c[] history, VRNA__Policy__c[] current) {
			Map<Id, VRNA__Policy__c> historyMap = new Map<Id, VRNA__Policy__c>(history);
			updatePolicyStatus(history, current);
			RI_Policy_UpdateDuplicateIdentifier.handleDuplicateIdentifier(current);
			RI_Policy_CCV.handleCCVPolicy(current, historyMap);
            RI_ProposedCarrier.handleProposalPolicy(current, historyMap);
            RI_Policy_ProposedCarrierMap.handleCarrierAndPremium(current, historyMap);
            RI_Policy_WrittenRestriction.handlePolicy(current, historyMap);
		}
	}

	public with sharing class AfterUpdate implements HandleTrigger {
		public void handle(VRNA__Policy__c[] history, VRNA__Policy__c[] current) {
			List<VRNA__Policy__c> ownerUpdatedPolicies = new List<VRNA__Policy__c>();
			Map<Id, VRNA__Policy__c> historyMap = new Map<Id, VRNA__Policy__c>(history);
			for (VRNA__Policy__c policy : current) {
				if (policy.OwnerId != historyMap.get(policy.Id).OwnerId) {
					ownerUpdatedPolicies.add(policy);
				}
			}
			if (!ownerUpdatedPolicies.isEmpty()) {
				RI_PolicyShare_Helper.sharePoliciesWithAgencyMembers(ownerUpdatedPolicies);
			}
		}
	}

	/**
	 * Method to update the Policy status comparing the effective date and expiration date
	 */
	private static void updatePolicyStatus(VRNA__Policy__c[] policyListOld, VRNA__Policy__c[] policyListNew) {
		Map<Id, VRNA__Policy__c> oldPolicyMap = new Map<Id, VRNA__Policy__c>(policyListOld);
		for (VRNA__Policy__c policy : policyListNew) {
			if (
				(policy.VRNA__Cancellation_Date__c != oldPolicyMap.get(policy.Id).VRNA__Cancellation_Date__c ||
				policy.VRNA__Effective_Date__c != oldPolicyMap.get(policy.Id).VRNA__Effective_Date__c) &&
				policy.VRNA__Cancellation_Date__c != null &&
				policy.VRNA__Effective_Date__c != null &&
				policy.VRNA__Cancellation_Date__c <= policy.VRNA__Effective_Date__c
			) {
				policy.VRNA__Status__c = 'Flat Cancelled';
			}
		}
	}
}