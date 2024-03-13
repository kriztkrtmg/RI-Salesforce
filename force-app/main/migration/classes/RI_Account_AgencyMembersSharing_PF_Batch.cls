@SuppressWarnings('PMD.CognitiveComplexity')
public with sharing class RI_Account_AgencyMembersSharing_PF_Batch implements Database.Batchable<SObject>{

    public Database.QueryLocator start(Database.BatchableContext bc){
        String query = 'SELECT Id, OwnerId FROM Account';
        return Database.getQueryLocator(query);
  	}
    
    public void execute(Database.BatchableContext bc, List<Account> scope){
        Map<Id, Id> subProducerProducerIdMap = new Map<Id, Id>();
        Map<Id, Set<Id>> agencyPlatformManagersMap = new Map<Id, Set<Id>>();
        Map<Id, Id> agencyMembersAgencyMap = new Map<Id, Id>();

        List<Agency__c> agencyList = [SELECT Id, 
                                      (SELECT Id, 
                                       Agency_Member_Role__c,
                                       Employee_Record_Account__c,
                                       Primary_Producer__c,
                                       User__c,
                                       User__r.IsActive,
                                       Agency__c
                                       FROM Agency_Members__r
                                       WHERE User__r.IsActive = TRUE ) 
                                      FROM Agency__c WHERE Agency_Type__c =: RI_Agency_Member.AGENCY_MEMBER_TYPE_PLATFORM AND Agency_Status__c =: RI_Agency_Member.AGENCY_MEMBER_STATUS_ACTIVE];
        
        for (Agency__c agency : agencyList) {
			for (Agency_Member__c agencyMember : agency.Agency_Members__r) {
				if (agencyMember.Agency_Member_Role__c == RI_Agency_Member.AGENCY_MEMBER_ROLE_SUB_PRODUCER) {
					subProducerProducerIdMap.put(agencyMember.User__c, agencyMember.Primary_Producer__c);
				}
				if (
						RI_Agency_Member.MANAGER_ROLES.contains(agencyMember.Agency_Member_Role__c)
					) {
					if (agencyPlatformManagersMap.containsKey(agencyMember.Agency__c)) {
						agencyPlatformManagersMap.get(agencyMember.Agency__c).add(agencyMember.User__c);
					} else {
						agencyPlatformManagersMap.put(agencyMember.Agency__c, new Set<Id>{ agencyMember.User__c });
					}
				}
				agencyMembersAgencyMap.put(agencyMember.User__c, agencyMember.Agency__c);
			}
		}
        
        List<AccountShare> accountShareList = new List<AccountShare>();
        
        for (Account account : scope) {
			Id accountOwnerId = account.OwnerId;
			Id producerId = subProducerProducerIdMap.get(accountOwnerId);

			// Check for Agency Managers within the agency
			Id agency = agencyMembersAgencyMap.get(accountOwnerId);
			if (agency != null) {
				Set<Id> agencyManagers = agencyPlatformManagersMap.get(agency);

				if (agencyManagers != null && !agencyManagers.isEmpty()) {
					// Add shares for Agency Managers (Read access)
					for (Id agencyManager : agencyManagers) {
						accountShareList.add(
							new AccountShare(
								AccountId = account.Id,
								UserOrGroupId = agencyManager,
								AccountAccessLevel = 'Edit',
								OpportunityAccessLevel = 'Edit',
								RowCause = 'Manual'
							)
						);
					}
				}

				// Add share for producer (Edit access) if applicable
				if (producerId != null) {
					accountShareList.add(
						new AccountShare(
							AccountId = account.Id,
							UserOrGroupId = producerId,
							AccountAccessLevel = 'Edit',
							OpportunityAccessLevel = 'Edit',
							RowCause = 'Manual'
						)
					);
				}
			}
		}
        
        if(accountShareList.size() > 0){
			List<Database.SaveResult> result = Database.insert(accountShareList, false);
			Logger.info('RI_Account_AgencyMembersSharing_PF_Batch');
            Logger.info(JSON.serialize(result));
            Logger.saveLog();
        }
    }
    
    public void finish(Database.BatchableContext bc){
        Logger.info('RI_Account_AgencyMembersSharing_PF_Batch Completed');
        Logger.saveLog();
  	}
}