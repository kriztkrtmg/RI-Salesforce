@SuppressWarnings('PMD.CognitiveComplexity, PMD.EmptyStatementBlock')
public with sharing class RI_Partner_AMSharing_Retail implements Database.Batchable<SObject> {
	public Database.QueryLocator start(Database.BatchableContext bc) {
		String query = 'SELECT Id, OwnerId FROM Partner__c';
		return Database.getQueryLocator(query);
	}

	public void execute(Database.BatchableContext bc, List<Partner__c> scope) {
		Map<Id, Agency__c> agencyMap = new Map<Id, Agency__c>(
			[
				SELECT
					Id,
					(
						SELECT
							Id,
							Agency_Member_Role__c,
							Employee_Record_Account__c,
							Primary_Producer__c,
							User__c,
							User__r.IsActive
						FROM Agency_Members__r
						WHERE User__c != NULL
					)
				FROM Agency__c
				WHERE
					Agency_Type__c = :RI_Agency_Member.AGENCY_MEMBER_TYPE_RETAIL
					AND Agency_Status__c = :RI_Agency_Member.AGENCY_MEMBER_STATUS_ACTIVE
			]
		);

		Map<Id, Map<Id, String>> agencyMemberAgencyRoleMap = new Map<Id, Map<Id, String>>();
		Map<Id, Set<Id>> agencyAgencyMemberUserIdsMap = new Map<Id, Set<Id>>();

		for (Agency__c agency : agencyMap.values()) {
			for (Agency_Member__c agencyMember : agency.Agency_Members__r) {
				if (agencyMember.User__r.IsActive) {
					if (agencyMemberAgencyRoleMap.containsKey(agencyMember.User__c)) {
						Map<Id, String> agencyRoleMap = agencyMemberAgencyRoleMap.get(agencyMember.User__c);
						agencyRoleMap.put(agency.Id, agencyMember.Agency_Member_Role__c);
						agencyMemberAgencyRoleMap.put(agencyMember.User__c, agencyRoleMap);
					} else {
						Map<Id, String> agencyRoleMap = new Map<Id, String>();
						agencyRoleMap.put(agency.Id, agencyMember.Agency_Member_Role__c);
						agencyMemberAgencyRoleMap.put(agencyMember.User__c, agencyRoleMap);
					}
					if (agencyAgencyMemberUserIdsMap.containsKey(agency.Id)) {
						agencyAgencyMemberUserIdsMap.get(agency.Id).add(agencyMember.User__c);
					} else {
						agencyAgencyMemberUserIdsMap.put(agency.Id, new Set<Id>{ agencyMember.User__c });
					}
				}
			}
		}

		List<Partner__Share> partnerShareList = new List<Partner__Share>();

		for (Partner__c partner : scope) {
			Id partnerOwnerId = partner.OwnerId;
			if (agencyMemberAgencyRoleMap.containsKey(partnerOwnerId)) {
				Map<Id, String> partnerOwnerAgencyIdsMap = agencyMemberAgencyRoleMap.get(partnerOwnerId);
				Set<Id> partnerOwnerAgencyIds = partnerOwnerAgencyIdsMap.keySet();
				for (Id partnerOwnerAgencyId : partnerOwnerAgencyIds) {
					Set<Id> siblingUserIds = agencyAgencyMemberUserIdsMap.get(partnerOwnerAgencyId);
					for (Id siblingUserId : siblingUserIds) {
						if (siblingUserId != partner.OwnerId) {
							if (
								agencyMemberAgencyRoleMap.containsKey(siblingUserId) &&
								agencyMemberAgencyRoleMap.get(siblingUserId).get(partnerOwnerAgencyId) !=
								RI_Agency_Member.AGENCY_MEMBER_ROLE_SUB_PRODUCER
							) {
								partnerShareList.add(
									new Partner__Share(
										ParentId = partner.Id,
										UserOrGroupId = siblingUserId,
										AccessLevel = 'Edit',
										RowCause = 'Manual'
									)
								);
							}
						}
					}
				}
			}
		}

		if (!partnerShareList.isEmpty()) {
			List<Database.SaveResult> result = Database.insert(partnerShareList, false);
			String logInfo = String.format('{0} Partner__Share Objects Inserted!!', new List<Object>{ result.size() });
			Logger.info(logInfo);
		}
	}

	public void finish(Database.BatchableContext bc) {
		Logger.info('RI_Partner_AMSharing_Retail Batch completed');
		Logger.saveLog();
	}
}
