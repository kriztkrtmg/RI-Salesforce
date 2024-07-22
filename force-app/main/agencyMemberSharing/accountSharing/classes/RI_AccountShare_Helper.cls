public with sharing class RI_AccountShare_Helper {
	private static final String ACCESS_LEVEL = 'Edit';
	private static final String ROW_CAUSE = 'Manual';

	/**
	 * Method to share Account records with Agency Members
	 */
	@SuppressWarnings('PMD.CognitiveComplexity')
	public static void shareAccountsWithAgencyMembers(Account[] accountList) {
		// Listing out all the account's owner Ids
		Set<Id> accountOwnerIdsSet = new Set<Id>();
		for (Account account : accountList) {
			accountOwnerIdsSet.add(account.OwnerId);
		}

		Map<Id, Set<Id>> agencyMemberAgencyMap = RI_AMSharing_Utility.getAgencyMemberAgencyMap(accountOwnerIdsSet);
		Set<Id> allAgencyIds = RI_AMSharing_Utility.getAllAgencyIds(agencyMemberAgencyMap);
		Map<Id, Agency__c> agencyInfoForAgencies = RI_AMSharing_Utility.getAgencyInfoForAgencies(allAgencyIds);
		Map<Id, RI_AMSharing_Utility.AMSharingMapsWrapper> agencyWiseAMSharingMapsWrapper = RI_AMSharing_Utility.getagencyWiseAMSharingMapsWrapper(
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
							generateAccountSharesForRetail(account, agencyWiseAMSharingMapsWrapper.get(agencyId))
						);
					} else if (
						(agencyInfoForAgencies.get(agencyId).Agency_Type__c ==
						RI_Agency_Member.AGENCY_MEMBER_TYPE_HIVE ||
						agencyInfoForAgencies.get(agencyId).Agency_Type__c ==
						RI_Agency_Member.AGENCY_MEMBER_TYPE_PLATFORM) && account.Branch__c == 'Platform'
					) {
						accountShareList.addAll(
							generateAccountSharesForPlatformOrHive(
								account,
								agencyWiseAMSharingMapsWrapper.get(agencyId)
							)
						);
					} else {
						System.debug('Invalid Agency Type');
					}
				}
			}
		}

		if (!accountShareList.isEmpty()) {
			new RI_Without_Sharing_Account().insertAccountShares(accountShareList);
		}
	}

	private static List<AccountShare> generateAccountSharesForPlatformOrHive(
		Account account,
		RI_AMSharing_Utility.AMSharingMapsWrapper sharingMaps
	) {
		List<AccountShare> accountShares = new List<AccountShare>();
		List<Id> sharingCreatedForIds = new List<Id>();

		Set<Id> agencyManagers = sharingMaps.agencyMembersWithManagersRoles;
		if (!agencyManagers.isEmpty()) {
			for (Id agencyManager : agencyManagers) {
				if (account.OwnerId != agencyManager && sharingMaps.isAgencyMemberActiveUser.get(account.OwnerId)) {
					accountShares.add(createAccountShare(account, agencyManager));
					sharingCreatedForIds.add(agencyManager);
				}
			}
		}

		Id producerId = sharingMaps.subProducerProducerIdMap.get(account.OwnerId);
		if (
			producerId != null &&
			!sharingCreatedForIds.contains(producerId) &&
			sharingMaps.isAgencyMemberActiveUser.get(producerId)
		) {
			accountShares.add(createAccountShare(account, producerId));
		}

		return accountShares;
	}

	private static List<AccountShare> generateAccountSharesForRetail(
		Account account,
		RI_AMSharing_Utility.AMSharingMapsWrapper sharingMaps
	) {
		List<AccountShare> accountShares = new List<AccountShare>();

		Set<Id> siblingUserIds = sharingMaps.agencyMembersOfAgency.clone();
		siblingUserIds.remove(account.OwnerId);

		for (Id siblingUserId : siblingUserIds) {
			if (
				sharingMaps.agencyMemberRoleMap.get(siblingUserId) !=
				RI_Agency_Member.AGENCY_MEMBER_ROLE_SUB_PRODUCER &&
				sharingMaps.isAgencyMemberActiveUser.get(siblingUserId)
			) {
				accountShares.add(createAccountShare(account, siblingUserId));
			}
		}
		return accountShares;
	}

	private static AccountShare createAccountShare(Account account, Id userOrGroupId) {
		return new AccountShare(
			AccountId = account.Id,
			UserOrGroupId = userOrGroupId,
			AccountAccessLevel = ACCESS_LEVEL,
			OpportunityAccessLevel = ACCESS_LEVEL,
			RowCause = ROW_CAUSE
		);
	}

	/**
	 * Without Sharing is used because we are trying to give access
	 * of records to the User who doesn't have the access
	 */
	private without sharing class RI_Without_Sharing_Account {
		private void insertAccountShares(List<AccountShare> accountShareList) {
			List<Database.SaveResult> result = Database.insert(accountShareList, false);
		}
	}
}
