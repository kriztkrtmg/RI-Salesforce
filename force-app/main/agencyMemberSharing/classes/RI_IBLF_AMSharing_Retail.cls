public with sharing class RI_IBLF_AMSharing_Retail implements Database.Batchable<SObject> {
	private static final String ACCESS_LEVEL = 'Edit';
	private static final String ROW_CAUSE = 'Manual';

	public Database.QueryLocator start(Database.BatchableContext bc) {
		return Database.getQueryLocator([SELECT Id, OwnerId FROM Inbound_Lead_Form__c]);
	}

	public void execute(Database.BatchableContext bc, List<Inbound_Lead_Form__c> scope) {
		RI_AMSharing_Utility.AMSharingMapsWrapper sharingMaps = RI_AMSharing_Utility.getSharingMaps(
			RI_Agency_Member.AGENCY_MEMBER_TYPE_RETAIL
		);
		List<Inbound_Lead_Form__Share> iblfShares = generateIBLFShares(scope, sharingMaps);
		insertIBLFShares(iblfShares);
	}

	public List<Inbound_Lead_Form__Share> generateIBLFShares(
		List<Inbound_Lead_Form__c> scope,
		RI_AMSharing_Utility.AMSharingMapsWrapper sharingMaps
	) {
		List<Inbound_Lead_Form__Share> iblfShares = new List<Inbound_Lead_Form__Share>();

		for (Inbound_Lead_Form__c iblf : scope) {
			Set<Id> siblingUserIds = getSiblingsUserIds(iblf, sharingMaps);
			for (Id siblingUserId : siblingUserIds) {
				if (shouldAddIBLFShare(siblingUserId, iblf.OwnerId, sharingMaps)) {
					iblfShares.add(getIBLFShare(iblf, siblingUserId));
				}
			}
		}

		return iblfShares;
	}

	private Set<Id> getSiblingsUserIds(
		Inbound_Lead_Form__c iblf,
		RI_AMSharing_Utility.AMSharingMapsWrapper sharingMaps
	) {
		Id iblfOwnerId = iblf.OwnerId;
		Map<Id, String> iblfOwnerAgencyIdsMap = sharingMaps.agencyMemberAgencyRoleMap.get(iblfOwnerId);
		Set<Id> siblingUserIds = new Set<Id>();

		if (iblfOwnerAgencyIdsMap != null) {
			for (Id iblfOwnerAgencyId : iblfOwnerAgencyIdsMap.keySet()) {
				siblingUserIds.addAll(
					sharingMaps.agencyAgencyMemberUserIdsMap.containsKey(iblfOwnerAgencyId)
						? sharingMaps.agencyAgencyMemberUserIdsMap.get(iblfOwnerAgencyId)
						: new Set<Id>()
				);
			}
		}

		siblingUserIds.remove(iblfOwnerId);
		return siblingUserIds;
	}

	private Boolean shouldAddIBLFShare(
		Id siblingUserId,
		Id iblfOwnerId,
		RI_AMSharing_Utility.AMSharingMapsWrapper sharingMaps
	) {
		Map<Id, Map<Id, String>> agencyMemberAgencyRoleMap = sharingMaps.agencyMemberAgencyRoleMap;
		Map<Id, String> userAgencyRoles = agencyMemberAgencyRoleMap.get(siblingUserId);

		return userAgencyRoles != null &&
			userAgencyRoles.get(iblfOwnerId) != RI_Agency_Member.AGENCY_MEMBER_ROLE_SUB_PRODUCER;
	}

	private Inbound_Lead_Form__Share getIBLFShare(Inbound_Lead_Form__c iblf, Id userOrGroupId) {
		return new Inbound_Lead_Form__Share(
			ParentId = iblf.Id,
			UserOrGroupId = userOrGroupId,
			AccessLevel = ACCESS_LEVEL,
			RowCause = ROW_CAUSE
		);
	}

	private void insertIBLFShares(List<Inbound_Lead_Form__Share> iblfShares) {
		if (!iblfShares.isEmpty()) {
			List<Database.SaveResult> results = Database.insert(iblfShares, false);
			Logger.info(results.size() + ' Inbound_Lead_Form__Share objects inserted.');
			Logger.info(JSON.serialize(results));
			Logger.saveLog();
		}
	}

	public void finish(Database.BatchableContext bc) {
		Logger.info('RI_IBLF_AMSharing_Retail Batch completed');
		Logger.saveLog();
	}
}
