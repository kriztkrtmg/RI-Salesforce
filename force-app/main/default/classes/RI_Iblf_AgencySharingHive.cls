@SuppressWarnings('PMD.EmptyStatementBlock, PMD.CognitiveComplexity')
public with sharing class RI_Iblf_AgencySharingHive implements Database.Batchable<SObject> {
	public Database.QueryLocator start(Database.BatchableContext bc) {
		String query = 'SELECT Id, OwnerId FROM Inbound_Lead_Form__c';
		return Database.getQueryLocator(query);
	}

	public void execute(Database.BatchableContext bc, List<Inbound_Lead_Form__c> scope) {
		Map<Id, Id> subProducerProducerId = new Map<Id, Id>();
		Map<Id, Set<Id>> agencyHiveManagersMap = new Map<Id, Set<Id>>();
		Map<Id, Id> agencyMembersAgencyMap = new Map<Id, Id>();

		List<Agency__c> agencyList = [
			SELECT
				Id,
				(
					SELECT
						Id,
						Agency__c,
						Agency_Member_Role__c,
						Employee_Record_Account__c,
						Primary_Producer__c,
						User__c,
						User__r.IsActive
					FROM Agency_Members__r
				)
			FROM Agency__c
			WHERE Agency_Type__c = :'Hive' AND Agency_Status__c = :'Active'
		];

		for (Agency__c agency : agencyList) {
			for (Agency_Member__c agencyMember : agency.Agency_Members__r) {
				if (agencyMember.User__r.IsActive) {
					if (agencyMember.Agency_Member_Role__c == 'Subproducer') {
						subProducerProducerId.put(agencyMember.User__c, agencyMember.Primary_Producer__c);
					}
					if (
						agencyMember.Agency_Member_Role__c == 'Hive Manager' ||
						agencyMember.Agency_Member_Role__c == 'Agency Manager' ||
						agencyMember.Agency_Member_Role__c == 'Account Manager' ||
						agencyMember.Agency_Member_Role__c == 'CSR'
					) {
						if (agencyHiveManagersMap.containsKey(agencyMember.Agency__c)) {
							agencyHiveManagersMap.get(agencyMember.Agency__c).add(agencyMember.User__c);
						} else {
							agencyHiveManagersMap.put(agencyMember.Agency__c, new Set<Id>{ agencyMember.User__c });
						}
					}
					agencyMembersAgencyMap.put(agencyMember.User__c, agencyMember.Agency__c);
				}
			}
		}

		List<Inbound_Lead_Form__Share> iblfShareList = new List<Inbound_Lead_Form__Share>();

		for (Inbound_Lead_Form__c iblf : scope) {
			Id iblfOwnerId = iblf.OwnerId;
			Id producerId = subProducerProducerId.get(iblfOwnerId);

			// Check for Agency Managers within the agency
			Id agency = agencyMembersAgencyMap.get(iblfOwnerId);
			if (agency != null) {
				Set<Id> agencyManagers = agencyHiveManagersMap.get(agency);

				if (agencyManagers != null && !agencyManagers.isEmpty()) {
					// Add shares for Agency Managers (Read access)
					for (Id agencyManager : agencyManagers) {
						iblfShareList.add(
							new Inbound_Lead_Form__Share(
								ParentId = iblf.Id,
								UserOrGroupId = agencyManager,
								AccessLevel = 'Edit', // Adjust level as needed
								RowCause = 'Manual'
							)
						);
					}

					// Add share for producer (Edit access) if applicable
					if (producerId != null) {
						iblfShareList.add(
							new Inbound_Lead_Form__Share(
								ParentId = iblf.Id,
								UserOrGroupId = producerId,
								AccessLevel = 'Edit', // Adjust level as needed
								RowCause = 'Manual'
							)
						);
					}
				}
			}
		}

		if (!iblfShareList.isEmpty()) {
			//insert accountShareList;
			List<Database.SaveResult> result = Database.insert(iblfShareList, false);
		}
	}

	public void finish(Database.BatchableContext bc) {
		// Add any post-processing actions here if needed
	}
}