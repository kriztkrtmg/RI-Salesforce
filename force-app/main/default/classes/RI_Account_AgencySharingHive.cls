@SuppressWarnings('PMD.EmptyStatementBlock, PMD.CognitiveComplexity')
public with sharing class RI_Account_AgencySharingHive implements Database.Batchable<SObject> {
	public Database.QueryLocator start(Database.BatchableContext bc) {
		String query = 'SELECT Id, OwnerId FROM Account';
		return Database.getQueryLocator(query);
	}

	public void execute(Database.BatchableContext bc, List<Account> scope) {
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
					WHERE User__r.IsActive = true
				)
			FROM Agency__c
			WHERE Agency_Type__c = :RI_Agency_Member.AGENCY_MEMBER_TYPE_HIVE AND Agency_Status__c = :RI_Agency_Member.AGENCY_MEMBER_STATUS_ACTIVE
		];

		for (Agency__c agency : agencyList) {
			for (Agency_Member__c agencyMember : agency.Agency_Members__r) {
				if (agencyMember.User__r.IsActive) {
					if (agencyMember.Agency_Member_Role__c == RI_Agency_Member.AGENCY_MEMBER_ROLE_SUB_PRODUCER) {
						subProducerProducerId.put(agencyMember.User__c, agencyMember.Primary_Producer__c);
					}
					if (
						agencyMember.Agency_Member_Role__c == RI_Agency_Member.AGENCY_MEMBER_ROLE_HIVE_MANAGER ||
						agencyMember.Agency_Member_Role__c == RI_Agency_Member.AGENCY_MEMBER_ROLE_AGENCY_MANAGER ||
						agencyMember.Agency_Member_Role__c == RI_Agency_Member.AGENCY_MEMBER_ROLE_ACCOUNT_MANAGER ||
						agencyMember.Agency_Member_Role__c == RI_Agency_Member.AGENCY_MEMBER_ROLE_CSR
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

		List<AccountShare> accountShareList = new List<AccountShare>();

		for (Account account : scope) {
			Id accountOwnerId = account.OwnerId;
			Id producerId = subProducerProducerId.get(accountOwnerId);

			// Check for Agency Managers within the agency
			Id agency = agencyMembersAgencyMap.get(accountOwnerId);
			if (agency != null) {
				Set<Id> agencyManagers = agencyHiveManagersMap.get(agency);

				if (agencyManagers != null && !agencyManagers.isEmpty()) {
					// Add shares for Agency Managers (Read access)
					for (Id agencyManager : agencyManagers) {
						accountShareList.add(
							new AccountShare(
								AccountId = account.Id,
								UserOrGroupId = agencyManager,
								AccountAccessLevel = 'Edit', // Adjust level as needed
								OpportunityAccessLevel = 'Edit', // Adjust level as needed
								RowCause = 'Manual'
							)
						);
					}

					// Add share for producer (Edit access) if applicable
					if (producerId != null) {
						accountShareList.add(
							new AccountShare(
								AccountId = account.Id,
								UserOrGroupId = producerId,
								AccountAccessLevel = 'Edit', // Adjust level as needed
								OpportunityAccessLevel = 'Edit', // Adjust level as needed
								RowCause = 'Manual'
							)
						);
					}
				}
			}
		}

		if (!accountShareList.isEmpty()) {
			//insert accountShareList;
			List<Database.SaveResult> result = Database.insert(accountShareList, false);
		}
	}

	public void finish(Database.BatchableContext bc) {
		// Add any post-processing actions here if needed
	}
}