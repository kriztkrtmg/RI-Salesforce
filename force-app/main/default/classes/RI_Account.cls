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
		}
	}

	public with sharing class AfterUpdate implements HandleTrigger {
		public void handle(Account[] history, Account[] current) {
			populateCountyFieldInAccountOnAddressUpdate(history, current);
			List<Account> ownerUpdatedAccounts = new List<Account>();
			Map<Id, Account> historyMap = new Map<Id, Account>(history);
			for (Account account : current) {
				if (account.OwnerId != historyMap.get(account.Id).OwnerId) {
					ownerUpdatedAccounts.add(account);
				}
			}
			if (!ownerUpdatedAccounts.isEmpty()) {
				RI_AccountShare_Helper.shareAccountsWithAgencyMembers(ownerUpdatedAccounts);
			}
		}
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
