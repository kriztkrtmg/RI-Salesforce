public with sharing class RI_Partner_AMSharing_Retail implements Database.Batchable<SObject> {
	private static final String ACCESS_LEVEL = 'Edit';
	private static final String ROW_CAUSE = 'Manual';

	public Database.QueryLocator start(Database.BatchableContext bc) {
		return Database.getQueryLocator([SELECT Id, OwnerId FROM Partner__c]);
	}

	public void execute(Database.BatchableContext bc, List<Partner__c> scope) {
		RI_AMSharing_Utility.AMSharingMapsWrapper sharingMaps = RI_AMSharing_Utility.getSharingMaps(
			RI_Agency_Member.AGENCY_MEMBER_TYPE_RETAIL
		);
		List<Partner__Share> partnerShares = generatePartnerShares(scope, sharingMaps);
		insertPartnerShares(partnerShares);
	}

	public List<Partner__Share> generatePartnerShares(
		List<Partner__c> scope,
		RI_AMSharing_Utility.AMSharingMapsWrapper sharingMaps
	) {
		List<Partner__Share> partnerShares = new List<Partner__Share>();

		for (Partner__c partner : scope) {
			Set<Id> siblingUserIds = getSiblingsUserIds(partner, sharingMaps);
			for (Id siblingUserId : siblingUserIds) {
				if (shouldAddPartnerShare(siblingUserId, partner.OwnerId, sharingMaps)) {
					partnerShares.add(getPartnerShare(partner, siblingUserId));
				}
			}
		}

		return partnerShares;
	}

	private Set<Id> getSiblingsUserIds(Partner__c partner, RI_AMSharing_Utility.AMSharingMapsWrapper sharingMaps) {
		Id partnerOwnerId = partner.OwnerId;
		Map<Id, String> partnerOwnerAgencyIdsMap = sharingMaps.agencyMemberAgencyRoleMap.get(partnerOwnerId);
		Set<Id> siblingUserIds = new Set<Id>();

		if (partnerOwnerAgencyIdsMap != null) {
			for (Id partnerOwnerAgencyId : partnerOwnerAgencyIdsMap.keySet()) {
				siblingUserIds.addAll(
					sharingMaps.agencyAgencyMemberUserIdsMap.containsKey(partnerOwnerAgencyId)
						? sharingMaps.agencyAgencyMemberUserIdsMap.get(partnerOwnerAgencyId)
						: new Set<Id>()
				);
			}
		}

		siblingUserIds.remove(partnerOwnerId);
		return siblingUserIds;
	}

	private Boolean shouldAddPartnerShare(
		Id siblingUserId,
		Id partnerOwnerId,
		RI_AMSharing_Utility.AMSharingMapsWrapper sharingMaps
	) {
		Map<Id, Map<Id, String>> agencyMemberAgencyRoleMap = sharingMaps.agencyMemberAgencyRoleMap;
		Map<Id, String> userAgencyRoles = agencyMemberAgencyRoleMap.get(siblingUserId);

		return userAgencyRoles != null &&
			userAgencyRoles.get(partnerOwnerId) != RI_Agency_Member.AGENCY_MEMBER_ROLE_SUB_PRODUCER;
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
		Logger.info('RI_Partner_AMSharing_Retail Batch completed');
		Logger.saveLog();
	}
}
