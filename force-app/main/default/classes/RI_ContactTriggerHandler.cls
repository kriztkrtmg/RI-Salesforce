@SuppressWarnings('PMD.ApexCRUDViolation')
public with sharing class RI_ContactTriggerHandler {
	interface HandleTrigger {
		void handle(Contact[] history, Contact[] current);
	}

	static Map<String, Type> handlerMap = new Map<String, Type>{
		'AFTER_UPDATE' => AfterUpdate.class,
		'AFTER_DELETE' => AfterDelete.class
	};

	public static void execute(Contact[] history, Contact[] current) {
		String key =
			(Trigger.isBefore ? 'BEFORE_' : 'AFTER_') +
			(Trigger.isInsert ? 'INSERT' : Trigger.isUpdate ? 'UPDATE' : Trigger.isDelete ? 'DELETE' : 'UNDELETE');

		if (handlerMap.containsKey(key)) {
			((HandleTrigger) (handlerMap.get(key).newInstance())).handle(history, current);
		}
	}

	public with sharing class AfterUpdate implements HandleTrigger {
		public void handle(Contact[] history, Contact[] current) {
			Set<Id> accountIdsWithEmptyEmailOrPhoneOnContact = new Set<Id>();
			Map<Id, Contact> historyMap = new Map<Id, Contact>(history);
			for (Contact contact : current) {
				if (
					contact.Phone != historyMap.get(contact.Id).Phone ||
					contact.Email != historyMap.get(contact.Id).Email
				) {
					if (String.isBlank(contact.Phone) || String.isBlank(contact.Email)) {
						accountIdsWithEmptyEmailOrPhoneOnContact.add(contact.AccountId);
					}
				}
			}

			if (!accountIdsWithEmptyEmailOrPhoneOnContact.isEmpty()) {
				List<VRNA__Policy__c> policies = getAllPoliciesAssociatedToAccounts(
					accountIdsWithEmptyEmailOrPhoneOnContact
				);
				if (!policies.isEmpty()) {
					RI_PolicyRiskFlagging.evaluateAndFlagEngagementRelatedRisk(policies);
				}
			}
		}
	}

	public with sharing class AfterDelete implements HandleTrigger {
		public void handle(Contact[] history, Contact[] current) {
			Set<Id> accountIdsOfDeletedContact = new Set<Id>();
			for (Contact contact : history) {
				accountIdsOfDeletedContact.add(contact.AccountId);
			}

			if (!accountIdsOfDeletedContact.isEmpty()) {
				List<VRNA__Policy__c> policies = getAllPoliciesAssociatedToAccounts(accountIdsOfDeletedContact);

				if (!policies.isEmpty()) {
					RI_PolicyRiskFlagging.evaluateAndFlagEngagementRelatedRisk(policies);
				}
			}
		}
	}

	private static List<VRNA__Policy__c> getAllPoliciesAssociatedToAccounts(Set<Id> accountIds) {
		return [
			SELECT Id, VRNA__Account__c, Engagement_Related_Risk__c
			FROM VRNA__Policy__c
			WHERE VRNA__Account__c IN :accountIds AND CCV_Policy__c = FALSE
		];
	}
}
