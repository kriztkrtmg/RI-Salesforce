public with sharing class RI_Policy_AMSharing_Platform implements Database.Batchable<SObject> {
	private static final String ACCESS_LEVEL = 'Edit';
	private static final String ROW_CAUSE = 'Manual';

	public Database.QueryLocator start(Database.BatchableContext bc) {
		return Database.getQueryLocator([SELECT Id, OwnerId FROM VRNA__Policy__c]);
	}

	public void execute(Database.BatchableContext bc, List<VRNA__Policy__c> scope) {
		RI_AMSharing_Utility.AMSharingMapsWrapper sharingMaps = RI_AMSharing_Utility.getSharingMaps(
			RI_Agency_Member.AGENCY_MEMBER_TYPE_PLATFORM
		);
		List<VRNA__Policy__Share> policyShares = generatePolicyShares(scope, sharingMaps);
		insertPolicyShares(policyShares);
	}

	private List<VRNA__Policy__Share> generatePolicyShares(
		List<VRNA__Policy__c> scope,
		RI_AMSharing_Utility.AMSharingMapsWrapper sharingMaps
	) {
		List<VRNA__Policy__Share> policyShares = new List<VRNA__Policy__Share>();

		for (VRNA__Policy__c policy : scope) {
			Id policyOwnerId = policy.OwnerId;
			Id agencyId = sharingMaps.agencyMembersAgencyMap.get(policyOwnerId);
			if (agencyId != null) {
				Set<Id> agencyManagers = sharingMaps.agencyAgencyMembersWithManagersRolesMap.get(agencyId);
				if (agencyManagers != null && !agencyManagers.isEmpty()) {
					for (Id agencyManager : agencyManagers) {
						policyShares.add(getPolicyShare(policy, agencyManager));
					}
				}

				Id producerId = sharingMaps.subProducerProducerIdMap.get(policyOwnerId);
				if (producerId != null) {
					policyShares.add(getPolicyShare(policy, producerId));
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
			Logger.info(results.size() + ' VRNA__Policy__Share objects inserted.');
			Logger.info(JSON.serialize(results));
			Logger.saveLog();
		}
	}

	public void finish(Database.BatchableContext bc) {
		Logger.info('RI_Policy_AMSharing_Platform Batch completed');
		Logger.saveLog();
	}
}
