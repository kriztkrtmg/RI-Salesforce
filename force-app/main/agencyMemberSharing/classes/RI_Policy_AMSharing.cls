public with sharing class RI_Policy_AMSharing implements Database.Batchable<SObject> {
	private static final String ACCESS_LEVEL = 'Edit';
	private static final String ROW_CAUSE = 'Manual';

	private Id agencyId;
	private String agencyType;
	private String agencyName;
	private RI_AMSharing_Utility.AMSharingMapsWrapper sharingMaps;

	public RI_Policy_AMSharing(Id agencyId) {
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
					FROM VRNA__Policy__c
					WHERE OwnerId IN :sharingMaps.agencyMembersOfAgency
					AND VRNA__Branch__c = :agencyName
				]
			);
		} else {
			return Database.getQueryLocator(
				[
					SELECT Id, OwnerId
					FROM VRNA__Policy__c
					WHERE OwnerId IN :sharingMaps.agencyMembersOfAgency
				]
			);
		}
	}

	public void execute(Database.BatchableContext bc, List<VRNA__Policy__c> scope) {
		if (
			agencyType == RI_Agency_Member.AGENCY_MEMBER_TYPE_PLATFORM ||
			agencyType == RI_Agency_Member.AGENCY_MEMBER_TYPE_HIVE
		) {
			List<VRNA__Policy__Share> policyShares = generatePolicySharesForPlatformOrHive(scope);
			insertPolicyShares(policyShares);
		} else if (agencyType == RI_Agency_Member.AGENCY_MEMBER_TYPE_RETAIL) {
			List<VRNA__Policy__Share> policyShares = generatePolicySharesForRetail(scope);
			insertPolicyShares(policyShares);
		} else {
			System.debug('Invalid Agency Type');
		}
	}

	private List<VRNA__Policy__Share> generatePolicySharesForPlatformOrHive(List<VRNA__Policy__c> scope) {
		List<VRNA__Policy__Share> policyShares = new List<VRNA__Policy__Share>();
		List<Id> sharingCreatedForIds = new List<Id>();

		for (VRNA__Policy__c policy : scope) {
			Id policyOwnerId = policy.OwnerId;
			Set<Id> agencyManagers = sharingMaps.agencyMembersWithManagersRoles;
			if (!agencyManagers.isEmpty()) {
				for (Id agencyManager : agencyManagers) {
					if (policyOwnerId != agencyManager) {
						policyShares.add(getPolicyShare(policy, agencyManager));
						sharingCreatedForIds.add(agencyManager);
					}
				}
			}

			Id producerId = sharingMaps.subProducerProducerIdMap.get(policyOwnerId);
			if (producerId != null && !sharingCreatedForIds.contains(producerId)) {
				policyShares.add(getPolicyShare(policy, producerId));
			}
		}
		return policyShares;
	}

	private List<VRNA__Policy__Share> generatePolicySharesForRetail(List<VRNA__Policy__c> scope) {
		List<VRNA__Policy__Share> policyShares = new List<VRNA__Policy__Share>();

		for (VRNA__Policy__c policy : scope) {
			Id policyOwnerId = policy.OwnerId;
			Set<Id> siblingUserIds = sharingMaps.agencyMembersOfAgency.clone();
			siblingUserIds.remove(policyOwnerId);

			for (Id siblingUserId : siblingUserIds) {
				if (
					sharingMaps.agencyMemberRoleMap.get(siblingUserId) !=
					RI_Agency_Member.AGENCY_MEMBER_ROLE_SUB_PRODUCER
				) {
					policyShares.add(getPolicyShare(policy, siblingUserId));
				}
			}
		}
		return policyShares;
	}

	private VRNA__Policy__Share getPolicyShare(VRNA__Policy__c policy, Id userOrGroupId) {
		return new VRNA__Policy__Share(
			ParentId = policy.Id,
			UserOrGroupId = userOrGroupId,
			AccessLevel = ACCESS_LEVEL,
			RowCause = ROW_CAUSE
		);
	}

	private void insertPolicyShares(List<VRNA__Policy__Share> policyShares) {
		if (!policyShares.isEmpty()) {
			List<Database.SaveResult> results = Database.insert(policyShares, false);
			Logger.info(JSON.serialize(results));
			Logger.saveLog();
		}
	}

	public void finish(Database.BatchableContext bc) {
		Logger.info('RI_Policy_AMSharing Batch Completed');
		Logger.saveLog();
	}
}
