@SuppressWarnings('PMD.ApexCRUDViolation')
public with sharing class RI_Account {
	public static Boolean addressVerified = false;

	interface HandleTrigger {
		void handle(Account[] history, Account[] current);
	}

	static Map<String, Type> handlerMap = new Map<String, Type>{
		'AFTER_INSERT' => AfterInsert.class,
		'AFTER_UPDATE' => AfterUpdate.class
	};

	public static void execute(Account[] history, Account[] current) {
		String key =
			(Trigger.isBefore ? 'BEFORE_' : 'AFTER_') +
			(Trigger.isInsert ? 'INSERT' : Trigger.isUpdate ? 'UPDATE' : Trigger.isDelete ? 'DELETE' : 'UNDELETE');

		if (handlerMap.containsKey(key)) {
			((HandleTrigger) (handlerMap.get(key).newInstance())).handle(history, current);
		}
	}

	public with sharing class AfterInsert implements HandleTrigger {
		public void handle(Account[] history, Account[] current) {
			populateCountyFieldInAccountOnInsert(current);
			if (!Test.isRunningTest()) {
				RI_AccountShare_Helper.shareAccountsWithAgencyMembers(current);
			}
			//Handle NIPR sync for employee account
			Set<Id> accountIds = new Set<Id>();
			for (Account account : current) {
				accountIds.add(account.Id);
			}
			RI_EmployeeAccountNIPRSync.syncNIPR(accountIds);
		}
	}

	public with sharing class AfterUpdate implements HandleTrigger {
		public void handle(Account[] history, Account[] current) {
			populateCountyFieldInAccountOnAddressUpdate(history, current);
			handleNIPR(history, current);
			List<Account> ownerUpdatedAccounts = new List<Account>();
			Set<Id> accountIdsWithEmptyEmailOrPhone = new Set<Id>();
			Map<Id, Account> historyMap = new Map<Id, Account>(history);
			Set<Id> accountIds = new Set<Id>();
			for (Account account : current) {
				if (account.OwnerId != historyMap.get(account.Id).OwnerId) {
					ownerUpdatedAccounts.add(account);
				}

				if (
					account.Phone != historyMap.get(account.Id).Phone ||
					account.VRNA__Email__c != historyMap.get(account.Id).VRNA__Email__c
				) {
					if (String.isBlank(account.Phone) || String.isBlank(account.VRNA__Email__c)) {
						accountIdsWithEmptyEmailOrPhone.add(account.Id);
					}
				}
			}

			if (!ownerUpdatedAccounts.isEmpty()) {
				RI_AccountShare_Helper.shareAccountsWithAgencyMembers(ownerUpdatedAccounts);
			}

			if (!accountIdsWithEmptyEmailOrPhone.isEmpty()) {
				List<VRNA__Policy__c> policies = getAllPoliciesAssociatedToAccounts(accountIdsWithEmptyEmailOrPhone);
				if (!policies.isEmpty()) {
					RI_PolicyRiskFlagging.evaluateAndFlagEngagementRelatedRisk(policies);
				}
			}
		}
	}

	private static void handleNIPR(Account[] oldAccounts, Account[] newAccounts) {
		Map<Id, Account> oldMap = new Map<Id, Account>(oldAccounts);
		Set<Id> changedAccounts = new Set<Id>();

		for (Account acc : newAccounts) {
			Account oldAcc = oldMap.get(acc.Id);
			if (oldAcc != null && acc.National_Producer_Number__c != oldAcc.National_Producer_Number__c) {
				changedAccounts.add(acc.Id);
			}
		}

		if (changedAccounts.isEmpty()) {
			return;
		}
		//Handle NIPR sync for employee account
		RI_EmployeeAccountNIPRSync.syncNIPR(changedAccounts);
	}

	/**
	 * Returns all policies associated to the given accounts
	 */
	private static List<VRNA__Policy__c> getAllPoliciesAssociatedToAccounts(Set<Id> accountIds) {
		return [
			SELECT Id, VRNA__Account__c, Engagement_Related_Risk__c
			FROM VRNA__Policy__c
			WHERE VRNA__Account__c IN :accountIds AND CCV_Policy__c = FALSE
		];
	}

	/**
	 * Populates County field in Account object by
	 * making API call to Google
	 */
	private static void populateCountyFieldInAccountOnInsert(Account[] accountListNew) {
		Set<Id> accountIds = new Set<Id>();
		for (Account account : accountListNew) {
			if (
				String.isNotBlank(account.ShippingStreet) &&
				String.isNotBlank(account.ShippingCity) &&
				String.isNotBlank(account.ShippingStateCode) &&
				String.isNotBlank(account.ShippingPostalCode)
			) {
				accountIds.add(account.Id);
			}
		}
		if (!accountIds.isEmpty()) {
			RI_AddressVerificationService.processAddressVerifications('Account', accountIds);
		}
	}

	/**
	 * Populates County field in Account object by
	 * making API call to Google
	 */
	private static void populateCountyFieldInAccountOnAddressUpdate(
		Account[] accountListOld,
		Account[] accountListNew
	) {
		if (addressVerified) {
			return;
		}
		Set<Id> accountIds = new Set<Id>();
		Map<Id, Account> oldAccountMap = new Map<Id, Account>(accountListOld);

		for (Account account : accountListNew) {
			if (
				account.ShippingStreet != oldAccountMap.get(account.Id).ShippingStreet &&
				account.ShippingCity != oldAccountMap.get(account.Id).ShippingCity &&
				account.ShippingStateCode != oldAccountMap.get(account.Id).ShippingStateCode &&
				account.ShippingPostalCode != oldAccountMap.get(account.Id).ShippingPostalCode
			) {
				accountIds.add(account.Id);
			}
		}
		if (!accountIds.isEmpty()) {
			RI_AddressVerificationService.processAddressVerifications('Account', accountIds);
		}
	}
}
