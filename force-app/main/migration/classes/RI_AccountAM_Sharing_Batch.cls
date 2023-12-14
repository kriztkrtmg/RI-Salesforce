@SuppressWarnings('PMD.CognitiveComplexity, PMD.EmptyStatementBlock')
public class RI_AccountAM_Sharing_Batch implements Database.Batchable<SObject>{

    public Database.QueryLocator start(Database.BatchableContext bc){
        String query = 'SELECT Id, OwnerId FROM Account';
        return Database.getQueryLocator(query);
    }
    
    public void execute(Database.BatchableContext bc, List<Account> scope){
        
        Map<Id, Agency__c> agencyMap = new Map<Id, Agency__c>([
            SELECT Id,
            (SELECT Id, Agency_Member_Role__c, Employee_Record_Account__c, Primary_Producer__c, User__c, User__r.IsActive FROM Agency_Members__r WHERE User__c != null)
            FROM Agency__c
            WHERE Agency_Type__c = 'Retail'
            AND Agency_Status__c = 'Active'
        ]);
        
        Map<Id, Id> agencyMemberAgencyMap = new Map<Id, Id>();
        Map<Id, Set<Id>> agencyAgencyMemberUserIdsMap = new Map<Id, Set<Id>>();
        
        for(Agency__c agency : agencyMap.values()){
            for(Agency_Member__c agencyMember : agency.Agency_Members__r){
                if(agencyMember.User__r.IsActive){
                    agencyMemberAgencyMap.put(agencyMember.User__c, agency.Id);
                    if(agencyAgencyMemberUserIdsMap.containsKey(agency.Id)){
                        agencyAgencyMemberUserIdsMap.get(agency.Id).add(agencyMember.User__c);
                    }
                    else{
                        agencyAgencyMemberUserIdsMap.put(agency.Id, new Set<Id> { agencyMember.User__c });
                    }
                }
            }
        }
        
        List<AccountShare> accountShareList = new List<AccountShare>();
        
        for(Account account : scope){
            Id accountOwnerId = account.OwnerId;
            System.debug('The agencyMemberAgencyMap is : ' + JSON.serialize(agencyMemberAgencyMap));
            System.debug('The agencyAgencyMemberUserIdsMap is : ' + JSON.serialize(agencyAgencyMemberUserIdsMap));
            Id accountOwnerAgencyId = agencyMemberAgencyMap.get(accountOwnerId);
            if(accountOwnerAgencyId != null){
                Set<Id> siblingUserIds = agencyAgencyMemberUserIdsMap.get(accountOwnerAgencyId);
                for(Id siblingUserId : siblingUserIds){
                    if(siblingUserId != account.OwnerId){
                        accountShareList.add(new AccountShare(
                            UserOrGroupId = siblingUserId,
                            AccountAccessLevel = 'Edit',
                            OpportunityAccessLevel = 'Edit',
                            RowCause = 'Manual',
                            AccountId = account.Id
                        ));
                    }
                }
            }
        }
        
        if(accountShareList.size() > 0){
            insert accountShareList;
        }
    }
    
    public void finish(Database.BatchableContext bc){
        
    }
}