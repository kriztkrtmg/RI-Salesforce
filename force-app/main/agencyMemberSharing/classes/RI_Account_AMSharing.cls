public with sharing class RI_Account_AMSharing implements Database.Batchable<SObject> {
	private static final String ACCOUNT_ACCESS_LEVEL = 'Edit';
	private static final String OPPORTUNITY_ACCESS_LEVEL = 'Edit';
	private static final String ROW_CAUSE = 'Manual';

	private Id agencyId;
	private String agencyType;
	private String agencyName;
	private RI_AMSharing_Utility.AMSharingMapsWrapper sharingMaps;

	public RI_Account_AMSharing(Id agencyId) {
		this.agencyId = agencyId;
		this.sharingMaps = RI_AMSharing_Utility.getSharingMaps(agencyId);

		Agency__c agency = [SELECT Name, Agency_Type__c FROM Agency__c WHERE Id = :agencyId][0];
		this.agencyType = agency.Agency_Type__c;
		this.agencyName = agency.Name;
	}

	public Database.QueryLocator start(Database.BatchableContext bc) {
		if (agencyType == RI_Agency_Member.AGENCY_MEMBER_TYPE_RETAIL) {
			return Database.getQueryLocator(
				[
					SELECT Id, OwnerId
					FROM Account
					WHERE OwnerId IN :sharingMaps.agencyMembersOfAgency AND Branch__c = :agencyName
				]
			);
		} else {
			return Database.getQueryLocator(
				[
					SELECT Id, OwnerId
					FROM Account
					WHERE OwnerId IN :sharingMaps.agencyMembersOfAgency
				]
			);
		}
	}

	public void execute(Database.BatchableContext bc, List<Account> scope) {
		if (
			agencyType == RI_Agency_Member.AGENCY_MEMBER_TYPE_PLATFORM ||
			agencyType == RI_Agency_Member.AGENCY_MEMBER_TYPE_HIVE
		) {
			List<AccountShare> accountShares = generateAccountSharesForPlatformOrHive(scope);
			upsertAccountShares(accountShares);
		} else if (agencyType == RI_Agency_Member.AGENCY_MEMBER_TYPE_RETAIL) {
			List<AccountShare> accountShares = generateAccountSharesForRetail(scope);
			upsertAccountShares(accountShares);
		} else {
			System.debug('Invalid Agency Type');
		}
	}

	private List<AccountShare> generateAccountSharesForPlatformOrHive(List<Account> scope) {
		List<AccountShare> accountShares = new List<AccountShare>();
		List<Id> sharingCreatedForIds = new List<Id>();

		for (Account account : scope) {
			Id accountOwnerId = account.OwnerId;
			Set<Id> agencyManagers = sharingMaps.agencyMembersWithManagersRoles;
			if (!agencyManagers.isEmpty()) {
				for (Id agencyManager : agencyManagers) {
					if (accountOwnerId != agencyManager) {
						accountShares.add(getAccountShare(account, agencyManager));
						sharingCreatedForIds.add(agencyManager);
					}
				}
			}

			Id producerId = sharingMaps.subProducerProducerIdMap.get(accountOwnerId);
			if (producerId != null && !sharingCreatedForIds.contains(producerId)) {
				accountShares.add(getAccountShare(account, producerId));
			}
		}
		return accountShares;
	}

	private List<AccountShare> generateAccountSharesForRetail(List<Account> scope) {
		List<AccountShare> accountShares = new List<AccountShare>();

		for (Account account : scope) {
			Id accountOwnerId = account.OwnerId;
			Set<Id> siblingUserIds = sharingMaps.agencyMembersOfAgency.clone();
			siblingUserIds.remove(accountOwnerId);

			for (Id siblingUserId : siblingUserIds) {
				if (
					sharingMaps.agencyMemberRoleMap.get(siblingUserId) !=
					RI_Agency_Member.AGENCY_MEMBER_ROLE_SUB_PRODUCER
				) {
					accountShares.add(getAccountShare(account, siblingUserId));
				}
			}
		}
		return accountShares;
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

	private void upsertAccountShares(List<AccountShare> accountShares) {
		if (!accountShares.isEmpty()) {
			List<Database.UpsertResult> results = Database.upsert(accountShares, false);
			Logger.info(JSON.serialize(results));
			Logger.saveLog();
		}
	}

	public void finish(Database.BatchableContext bc) {
		Logger.info('RI_Account_AMSharing Batch Completed');
		Logger.saveLog();
	}
}
