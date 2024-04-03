public with sharing class RI_Account_AMSharing_Retail implements Database.Batchable<SObject> {
	private static final String ACCOUNT_ACCESS_LEVEL = 'Edit';
	private static final String OPPORTUNITY_ACCESS_LEVEL = 'Edit';
	private static final String ROW_CAUSE = 'Manual';

	public Database.QueryLocator start(Database.BatchableContext bc) {
		return Database.getQueryLocator([SELECT Id, OwnerId FROM Account]);
	}

	public void execute(Database.BatchableContext bc, List<Account> scope) {
		RI_AMSharing_Utility.AMSharingMapsWrapper sharingMaps = RI_AMSharing_Utility.getSharingMaps(
			RI_Agency_Member.AGENCY_MEMBER_TYPE_RETAIL
		);
		List<AccountShare> accountShares = generateAccountShares(scope, sharingMaps);
		insertAccountShares(accountShares);
	}

	public List<AccountShare> generateAccountShares(
		List<Account> scope,
		RI_AMSharing_Utility.AMSharingMapsWrapper sharingMaps
	) {
		List<AccountShare> accountShares = new List<AccountShare>();

		for (Account account : scope) {
			Set<Id> siblingUserIds = getSiblingsUserIds(account, sharingMaps);
			for (Id siblingUserId : siblingUserIds) {
				if (shouldAddAccountShare(siblingUserId, account.OwnerId, sharingMaps)) {
					accountShares.add(getAccountShare(account, siblingUserId));
				}
			}
		}

		return accountShares;
	}

	private Set<Id> getSiblingsUserIds(Account account, RI_AMSharing_Utility.AMSharingMapsWrapper sharingMaps) {
		Id accountOwnerId = account.OwnerId;
		Map<Id, String> accountOwnerAgencyIdsMap = sharingMaps.agencyMemberAgencyRoleMap.get(accountOwnerId);
		Set<Id> siblingUserIds = new Set<Id>();

		if (accountOwnerAgencyIdsMap != null) {
			for (Id accountOwnerAgencyId : accountOwnerAgencyIdsMap.keySet()) {
				siblingUserIds.addAll(
					sharingMaps.agencyAgencyMemberUserIdsMap.containsKey(accountOwnerAgencyId)
						? sharingMaps.agencyAgencyMemberUserIdsMap.get(accountOwnerAgencyId)
						: new Set<Id>()
				);
			}
		}

		siblingUserIds.remove(accountOwnerId);
		return siblingUserIds;
	}

	private Boolean shouldAddAccountShare(
		Id siblingUserId,
		Id accountOwnerId,
		RI_AMSharing_Utility.AMSharingMapsWrapper sharingMaps
	) {
		Map<Id, Map<Id, String>> agencyMemberAgencyRoleMap = sharingMaps.agencyMemberAgencyRoleMap;
		Map<Id, String> userAgencyRoles = agencyMemberAgencyRoleMap.get(siblingUserId);

		return userAgencyRoles != null &&
			userAgencyRoles.get(accountOwnerId) != RI_Agency_Member.AGENCY_MEMBER_ROLE_SUB_PRODUCER;
	}

	private AccountShare getAccountShare(Account account, Id userOrGroupId) {
		return new AccountShare(
			AccountId = account.Id,
			UserOrGroupId = userOrGroupId,
			AccountAccessLevel = ACCOUNT_ACCESS_LEVEL,
			OpportunityAccessLevel = OPPORTUNITY_ACCESS_LEVEL,
			RowCause = ROW_CAUSE
		);
	}

	private void insertAccountShares(List<AccountShare> accountShares) {
		if (!accountShares.isEmpty()) {
			List<Database.SaveResult> results = Database.insert(accountShares, false);
			Logger.info(results.size() + ' AccountShare objects inserted.');
			Logger.info(JSON.serialize(results));
			Logger.saveLog();
		}
	}

	public void finish(Database.BatchableContext bc) {
		Logger.info('RI_Account_AMSharing_Platform Completed');
		Logger.saveLog();
	}
}
