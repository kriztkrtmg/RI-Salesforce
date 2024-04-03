public with sharing class RI_Policy_AMSharing_Retail implements Database.Batchable<SObject> {
	private static final String ACCESS_LEVEL = 'Edit';
	private static final String ROW_CAUSE = 'Manual';

	public Database.QueryLocator start(Database.BatchableContext bc) {
		return Database.getQueryLocator([SELECT Id, OwnerId FROM VRNA__Policy__c]);
	}

	public void execute(Database.BatchableContext bc, List<VRNA__Policy__c> scope) {
		RI_AMSharing_Utility.AMSharingMapsWrapper sharingMaps = RI_AMSharing_Utility.getSharingMaps(
			RI_Agency_Member.AGENCY_MEMBER_TYPE_RETAIL
		);
		List<VRNA__Policy__Share> policyShares = generatePolicyShares(scope, sharingMaps);
		insertPolicyShares(policyShares);
	}

	public List<VRNA__Policy__Share> generatePolicyShares(
		List<VRNA__Policy__c> scope,
		RI_AMSharing_Utility.AMSharingMapsWrapper sharingMaps
	) {
		List<VRNA__Policy__Share> policyShares = new List<VRNA__Policy__Share>();

		for (VRNA__Policy__c policy : scope) {
			Set<Id> siblingUserIds = getSiblingsUserIds(policy, sharingMaps);
			for (Id siblingUserId : siblingUserIds) {
				if (shouldAddPolicyShare(siblingUserId, policy.OwnerId, sharingMaps)) {
					policyShares.add(getPolicyShare(policy, siblingUserId));
				}
			}
		}

		return policyShares;
	}

	private Set<Id> getSiblingsUserIds(VRNA__Policy__c policy, RI_AMSharing_Utility.AMSharingMapsWrapper sharingMaps) {
		Id policyOwnerId = policy.OwnerId;
		Map<Id, String> policyOwnerAgencyIdsMap = sharingMaps.agencyMemberAgencyRoleMap.get(policyOwnerId);
		Set<Id> siblingUserIds = new Set<Id>();

		if (policyOwnerAgencyIdsMap != null) {
			for (Id policyOwnerAgencyId : policyOwnerAgencyIdsMap.keySet()) {
				siblingUserIds.addAll(
					sharingMaps.agencyAgencyMemberUserIdsMap.containsKey(policyOwnerAgencyId)
						? sharingMaps.agencyAgencyMemberUserIdsMap.get(policyOwnerAgencyId)
						: new Set<Id>()
				);
			}
		}

		siblingUserIds.remove(policyOwnerId);
		return siblingUserIds;
	}

	private Boolean shouldAddPolicyShare(
		Id siblingUserId,
		Id policyOwnerId,
		RI_AMSharing_Utility.AMSharingMapsWrapper sharingMaps
	) {
		Map<Id, Map<Id, String>> agencyMemberAgencyRoleMap = sharingMaps.agencyMemberAgencyRoleMap;
		Map<Id, String> userAgencyRoles = agencyMemberAgencyRoleMap.get(siblingUserId);

		return userAgencyRoles != null &&
			userAgencyRoles.get(policyOwnerId) != RI_Agency_Member.AGENCY_MEMBER_ROLE_SUB_PRODUCER;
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
			Logger.info(results.size() + ' VRNA__Policy__Share objects inserted.');
			Logger.info(JSON.serialize(results));
			Logger.saveLog();
		}
	}

	public void finish(Database.BatchableContext bc) {
		Logger.info('RI_Policy_AMSharing_Retail Batch completed');
		Logger.saveLog();
	}
}
