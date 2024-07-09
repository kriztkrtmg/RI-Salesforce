@SuppressWarnings('PMD.EmptyStatementBlock, PMD.CognitiveComplexity')
public with sharing class RI_Account {
	public static Boolean addressVerified = false;

	interface HandleTrigger {
		void handle(Account[] history, Account[] current);
	}

	static Type[] vTable = new List<Type>{
		DoNothing.class, // Before Insert
		AfterInsert.class, // After Insert
		DoNothing.class, // Before Update
		AfterUpdate.class, // After Update
		DoNothing.class, // Before Delete
		DoNothing.class, // After Delete
		DoNothing.class, // Before Undelete
		DoNothing.class // After Undelete
	};

	public static void execute(Account[] history, Account[] current) {
		((HandleTrigger) (vTable[
					(Trigger.isBefore ? 0 : 1) +
					(Trigger.isInsert ? 0 : Trigger.isUpdate ? 2 : Trigger.isDelete ? 4 : 6)
				]
				.newInstance()))
			.handle(history, current);
	}

	public with sharing class DoNothing implements HandleTrigger {
		public void handle(Account[] history, Account[] current) {
			// Placeholder class that does nothing
		}
	}

	public with sharing class AfterInsert implements HandleTrigger {
		public void handle(Account[] history, Account[] current) {
			populateCountyFieldInAccountOnInsert(current);
			shareAccountsWithAgencyMembers(current);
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
			if (ownerUpdatedAccounts.size() > 0){
				shareAccountsWithAgencyMembers(ownerUpdatedAccounts);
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
		if (accountIds.size() > 0) {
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
		if (accountIds.size() > 0) {
			RI_AddressVerificationService.processAddressVerifications('Account', accountIds);
		}
	}

	/**
	 * Method to share Account records with Agency Members
	 */
	private static void shareAccountsWithAgencyMembers(Account[] accountList) {
		// Listing out all the account's owner Ids
		Set<Id> accountOwnerIdsSet = new Set<Id>();
		for (Account account : accountList) {
			accountOwnerIdsSet.add(account.OwnerId);
		}

		Map<Id, Set<Id>> agencyMemberAgencyMap = RI_AMSharing_Helper.getAgencyMemberAgencyMap(accountOwnerIdsSet);
		Set<Id> allAgencyIds = RI_AMSharing_Helper.getAllAgencyIds(agencyMemberAgencyMap);
		Map<Id, Agency__c> agencyInfoForAgencies = RI_AMSharing_Helper.getAgencyInfoForAgencies(allAgencyIds);
		Map<Id, RI_AMSharing_Helper.MapsWrapperForAMSharing> agencyWiseMapsWrapper = RI_AMSharing_Helper.getAgencyWiseMapsWrapper(
			allAgencyIds
		);

		List<AccountShare> accountShareList = new List<AccountShare>();

		for (Account account : accountList) {
			if (agencyMemberAgencyMap.containsKey(account.OwnerId)) {
				Set<Id> accountOwnerAgencyIds = agencyMemberAgencyMap.get(account.OwnerId);
				for (Id agencyId : accountOwnerAgencyIds) {
					if (
						agencyInfoForAgencies.get(agencyId).Agency_Type__c ==
						RI_Agency_Member.AGENCY_MEMBER_TYPE_RETAIL &&
						agencyInfoForAgencies.get(agencyId).Name == account.Branch__c
					) {
						accountShareList.addAll(
							generateAccountSharesForRetail(account, agencyWiseMapsWrapper.get(agencyId))
						);
					} else if (
						(agencyInfoForAgencies.get(agencyId).Agency_Type__c ==
						RI_Agency_Member.AGENCY_MEMBER_TYPE_HIVE ||
						agencyInfoForAgencies.get(agencyId).Agency_Type__c ==
						RI_Agency_Member.AGENCY_MEMBER_TYPE_PLATFORM) && account.Branch__c == 'Platform'
					) {
						accountShareList.addAll(
							generateAccountSharesForPlatformOrHive(account, agencyWiseMapsWrapper.get(agencyId))
						);
					} else {
						System.debug('Invalid Agency Type');
					}
				}
			}
		}

		if (accountShareList.size() > 0) {
			new RI_WO_Account().insertAccountShareObjects(accountShareList);
		}
	}

	private static List<AccountShare> generateAccountSharesForPlatformOrHive(
		Account account,
		RI_AMSharing_Helper.MapsWrapperForAMSharing sharingMaps
	) {
		List<AccountShare> accountShares = new List<AccountShare>();
		List<Id> sharingCreatedForIds = new List<Id>();

		Set<Id> agencyManagers = sharingMaps.agencyMembersWithManagersRoles;
		if (!agencyManagers.isEmpty()) {
			for (Id agencyManager : agencyManagers) {
				if (account.OwnerId != agencyManager) {
					accountShares.add(getAccountShare(account, agencyManager));
					sharingCreatedForIds.add(agencyManager);
				}
			}
		}

		Id producerId = sharingMaps.subProducerProducerIdMap.get(account.OwnerId);
		if (producerId != null && !sharingCreatedForIds.contains(producerId)) {
			accountShares.add(getAccountShare(account, producerId));
		}

		return accountShares;
	}

	private static List<AccountShare> generateAccountSharesForRetail(
		Account account,
		RI_AMSharing_Helper.MapsWrapperForAMSharing sharingMaps
	) {
		List<AccountShare> accountShares = new List<AccountShare>();

		Set<Id> siblingUserIds = sharingMaps.agencyMembersOfAgency.clone();
		siblingUserIds.remove(account.OwnerId);

		for (Id siblingUserId : siblingUserIds) {
			if (
				sharingMaps.agencyMemberRoleMap.get(siblingUserId) != RI_Agency_Member.AGENCY_MEMBER_ROLE_SUB_PRODUCER
			) {
				accountShares.add(getAccountShare(account, siblingUserId));
			}
		}
		return accountShares;
	}

	private static AccountShare getAccountShare(Account account, Id userOrGroupId) {
		return new AccountShare(
			AccountId = account.Id,
			UserOrGroupId = userOrGroupId,
			AccountAccessLevel = 'Edit',
			OpportunityAccessLevel = 'Edit',
			RowCause = 'Manual'
		);
	}

	/**
	 * Without Sharing is used because we are trying to give access
	 * of records to the User who doesn't have the access
	 */
	private without sharing class RI_WO_Account {
		private void insertAccountShareObjects(List<AccountShare> accountShareList) {
			List<Database.SaveResult> result = Database.insert(accountShareList, false);
		}
	}
}
