public with sharing class RI_Partner_AMSharing_Platform implements Database.Batchable<SObject> {
	private static final String ACCESS_LEVEL = 'Edit';
	private static final String ROW_CAUSE = 'Manual';

	public Database.QueryLocator start(Database.BatchableContext bc) {
		return Database.getQueryLocator([SELECT Id, OwnerId FROM Partner__c]);
	}

	public void execute(Database.BatchableContext bc, List<Partner__c> scope) {
		RI_AMSharing_Utility.AMSharingMapsWrapper sharingMaps = RI_AMSharing_Utility.getSharingMaps(
			RI_Agency_Member.AGENCY_MEMBER_TYPE_PLATFORM
		);
		List<Partner__Share> partnerShares = generatePartnerShares(scope, sharingMaps);
		insertPartnerShares(partnerShares);
	}

	private List<Partner__Share> generatePartnerShares(
		List<Partner__c> scope,
		RI_AMSharing_Utility.AMSharingMapsWrapper sharingMaps
	) {
		List<Partner__Share> partnerShares = new List<Partner__Share>();

		for (Partner__c partner : scope) {
			Id partnerOwnerId = partner.OwnerId;
			Id agencyId = sharingMaps.agencyMembersAgencyMap.get(partnerOwnerId);
			if (agencyId != null) {
				Set<Id> agencyManagers = sharingMaps.agencyAgencyMembersWithManagersRolesMap.get(agencyId);
				if (agencyManagers != null && !agencyManagers.isEmpty()) {
					for (Id agencyManager : agencyManagers) {
						partnerShares.add(getPartnerShare(partner, agencyManager));
					}
				}

				Id producerId = sharingMaps.subProducerProducerIdMap.get(partnerOwnerId);
				if (producerId != null) {
					partnerShares.add(getPartnerShare(partner, producerId));
				}
			}
		}
		return partnerShares;
	}

	private Partner__Share getPartnerShare(Partner__c partner, Id userOrGroupId) {
		return new Partner__Share(
			ParentId = partner.Id,
			UserOrGroupId = userOrGroupId,
			AccessLevel = ACCESS_LEVEL,
			RowCause = ROW_CAUSE
		);
	}

	private void insertPartnerShares(List<Partner__Share> partnerShares) {
		if (!partnerShares.isEmpty()) {
			List<Database.SaveResult> results = Database.insert(partnerShares, false);
			Logger.info(results.size() + ' Partner__Share objects inserted.');
			Logger.info(JSON.serialize(results));
			Logger.saveLog();
		}
	}

	public void finish(Database.BatchableContext bc) {
		Logger.info('RI_Partner_AMSharing_Platform Batch completed');
		Logger.saveLog();
	}
}
