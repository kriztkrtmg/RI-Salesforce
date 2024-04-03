public with sharing class RI_IBLF_AMSharing_Hive implements Database.Batchable<SObject> {
	private static final String ACCESS_LEVEL = 'Edit';
	private static final String ROW_CAUSE = 'Manual';

	public Database.QueryLocator start(Database.BatchableContext bc) {
		return Database.getQueryLocator([SELECT Id, OwnerId FROM Inbound_Lead_Form__c]);
	}

	public void execute(Database.BatchableContext bc, List<Inbound_Lead_Form__c> scope) {
		RI_AMSharing_Utility.AMSharingMapsWrapper sharingMaps = RI_AMSharing_Utility.getSharingMaps(
			RI_Agency_Member.AGENCY_MEMBER_TYPE_HIVE
		);
		List<Inbound_Lead_Form__Share> iblfShares = generateIBLFShares(scope, sharingMaps);
		insertIBLFShares(iblfShares);
	}

	private List<Inbound_Lead_Form__Share> generateIBLFShares(
		List<Inbound_Lead_Form__c> scope,
		RI_AMSharing_Utility.AMSharingMapsWrapper sharingMaps
	) {
		List<Inbound_Lead_Form__Share> iblfShares = new List<Inbound_Lead_Form__Share>();

		for (Inbound_Lead_Form__c iblf : scope) {
			Id iblfOwnerId = iblf.OwnerId;
			Id producerId = sharingMaps.subProducerProducerIdMap.get(iblfOwnerId);

			Id agencyId = sharingMaps.agencyMembersAgencyMap.get(iblfOwnerId);
			if (agencyId != null) {
				Set<Id> agencyManagers = sharingMaps.agencyAgencyMembersWithManagersRolesMap.get(agencyId);
				if (agencyManagers != null && !agencyManagers.isEmpty()) {
					for (Id agencyManager : agencyManagers) {
						addIBLFShare(iblfShares, iblf, agencyManager);
					}
				}

				if (producerId != null) {
					addIBLFShare(iblfShares, iblf, producerId);
				}
			}
		}
		return iblfShares;
	}

	private void addIBLFShare(List<Inbound_Lead_Form__Share> iblfShares, Inbound_Lead_Form__c iblf, Id userOrGroupId) {
		iblfShares.add(
			new Inbound_Lead_Form__Share(
				ParentId = iblf.Id,
				UserOrGroupId = userOrGroupId,
				AccessLevel = ACCESS_LEVEL,
				RowCause = ROW_CAUSE
			)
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
		Logger.info('RI_IBLF_AMSharing_Hive Batch completed');
		Logger.saveLog();
	}
}
