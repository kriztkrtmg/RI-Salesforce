public with sharing class RI_Account_AMSharing_Hive implements Database.Batchable<SObject> {
	private static final String ACCOUNT_ACCESS_LEVEL = 'Edit';
	private static final String OPPORTUNITY_ACCESS_LEVEL = 'Edit';
	private static final String ROW_CAUSE = 'Manual';

	public Database.QueryLocator start(Database.BatchableContext bc) {
		return Database.getQueryLocator([SELECT Id, OwnerId FROM Account]);
	}

	public void execute(Database.BatchableContext bc, List<Account> scope) {
		RI_AMSharing_Utility.AMSharingMapsWrapper sharingMaps = RI_AMSharing_Utility.getSharingMaps(
			RI_Agency_Member.AGENCY_MEMBER_TYPE_HIVE
		);
		List<AccountShare> accountShares = generateAccountShares(scope, sharingMaps);
		insertAccountShares(accountShares);
	}

	private List<AccountShare> generateAccountShares(
		List<Account> scope,
		RI_AMSharing_Utility.AMSharingMapsWrapper sharingMaps
	) {
		List<AccountShare> accountShares = new List<AccountShare>();

		for (Account account : scope) {
			Id accountOwnerId = account.OwnerId;
			Id producerId = sharingMaps.subProducerProducerIdMap.get(accountOwnerId);

			Id agencyId = sharingMaps.agencyMembersAgencyMap.get(accountOwnerId);
			if (agencyId != null) {
				Set<Id> agencyManagers = sharingMaps.agencyAgencyMembersWithManagersRolesMap.get(agencyId);
				if (agencyManagers != null && !agencyManagers.isEmpty()) {
					addAccountShares(accountShares, account, agencyManagers);
				}

				if (producerId != null) {
					addAccountShare(accountShares, account, producerId);
				}
			}
		}
		return accountShares;
	}

	private void addAccountShares(List<AccountShare> accountShares, Account account, Set<Id> userOrGroupIds) {
		for (Id userOrGroupId : userOrGroupIds) {
			addAccountShare(accountShares, account, userOrGroupId);
		}
	}

	private void addAccountShare(List<AccountShare> accountShares, Account account, Id userOrGroupId) {
		accountShares.add(
			new AccountShare(
				AccountId = account.Id,
				UserOrGroupId = userOrGroupId,
				AccountAccessLevel = ACCOUNT_ACCESS_LEVEL,
				OpportunityAccessLevel = OPPORTUNITY_ACCESS_LEVEL,
				RowCause = ROW_CAUSE
			)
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
		Logger.info('RI_Account_AMSharing_Hive Batch completed');
		Logger.saveLog();
	}
}
