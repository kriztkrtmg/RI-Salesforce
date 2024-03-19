@SuppressWarnings('PMD.CognitiveComplexity')
public with sharing class RI_Partner_AMSharing_Platform implements Database.Batchable<SObject> {
	public Database.QueryLocator start(Database.BatchableContext bc) {
		String query = 'SELECT Id, OwnerId FROM Partner__c';
		return Database.getQueryLocator(query);
	}

	public void execute(Database.BatchableContext bc, List<Partner__c> scope) {
		Map<Id, Id> subProducerProducerIdMap = new Map<Id, Id>();
		Map<Id, Set<Id>> agencyPlatformManagersMap = new Map<Id, Set<Id>>();
		Map<Id, Id> agencyMembersAgencyMap = new Map<Id, Id>();

		List<Agency__c> agencyList = [
			SELECT
				Id,
				(
					SELECT
						Id,
						Agency_Member_Role__c,
						Employee_Record_Account__c,
						Primary_Producer__c,
						User__c,
						User__r.IsActive,
						Agency__c
					FROM Agency_Members__r
					WHERE User__r.IsActive = TRUE
				)
			FROM Agency__c
			WHERE
				Agency_Type__c = :RI_Agency_Member.AGENCY_MEMBER_TYPE_PLATFORM
				AND Agency_Status__c = :RI_Agency_Member.AGENCY_MEMBER_STATUS_ACTIVE
		];

		for (Agency__c agency : agencyList) {
			for (Agency_Member__c agencyMember : agency.Agency_Members__r) {
				if (agencyMember.Agency_Member_Role__c == RI_Agency_Member.AGENCY_MEMBER_ROLE_SUB_PRODUCER) {
					subProducerProducerIdMap.put(agencyMember.User__c, agencyMember.Primary_Producer__c);
				}
				if (RI_Agency_Member.MANAGER_ROLES.contains(agencyMember.Agency_Member_Role__c)) {
					if (agencyPlatformManagersMap.containsKey(agencyMember.Agency__c)) {
						agencyPlatformManagersMap.get(agencyMember.Agency__c).add(agencyMember.User__c);
					} else {
						agencyPlatformManagersMap.put(agencyMember.Agency__c, new Set<Id>{ agencyMember.User__c });
					}
				}
				agencyMembersAgencyMap.put(agencyMember.User__c, agencyMember.Agency__c);
			}
		}

		List<Partner__Share> partnerShareList = new List<Partner__Share>();

		for (Partner__c partner : scope) {
			Id partnerOwnerId = partner.OwnerId;
			Id producerId = subProducerProducerIdMap.get(partnerOwnerId);

			// Check for Agency Managers within the agency
			if (agencyMembersAgencyMap.containsKey(partnerOwnerId)) {
				Id agency = agencyMembersAgencyMap.get(partnerOwnerId);
				Set<Id> agencyManagers = agencyPlatformManagersMap.get(agency);

				if (agencyManagers != null && !agencyManagers.isEmpty()) {
					// Add shares for Agency Managers (Read access)
					for (Id agencyManager : agencyManagers) {
						partnerShareList.add(
							new Partner__Share(
								ParentId = partner.Id,
								UserOrGroupId = agencyManager,
								AccessLevel = 'Edit', // Adjust level as needed
								RowCause = 'Manual'
							)
						);
					}
				}

				// Add share for producer (Edit access) if applicable
				if (producerId != null) {
					partnerShareList.add(
						new Partner__Share(
							ParentId = partner.Id,
							UserOrGroupId = producerId,
							AccessLevel = 'Edit', // Adjust level as needed
							RowCause = 'Manual'
						)
					);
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
		Logger.info('RI_Partner_AMSharing_Platform Batch Completed');
		Logger.saveLog();
	}
}
