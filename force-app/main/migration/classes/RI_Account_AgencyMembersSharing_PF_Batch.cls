@SuppressWarnings('PMD.EmptyStatementBlock')
public with sharing class RI_Account_AgencyMembersSharing_PF_Batch implements Database.Batchable<SObject>{

    public Database.QueryLocator start(Database.BatchableContext bc){
        String query = 'SELECT Id, OwnerId FROM Account';
        return Database.getQueryLocator(query);
  	}
    
    public void execute(Database.BatchableContext bc, List<Account> scope){
        Map<Id, Id> subProducerProducerId = new Map<Id, Id>();
        
        List<Agency__c> agencyList = [SELECT Id, 
                                      (SELECT Id, 
                                       Agency_Member_Role__c,
                                       Employee_Record_Account__c,
                                       Primary_Producer__c,
                                       User__c,
                                       User__r.IsActive
                                       FROM Agency_Members__r 
                                       WHERE Agency_Member_Role__c =: 'Subproducer' ) 
                                      FROM Agency__c WHERE Agency_Type__c =: 'Platform' AND Agency_Status__c =: 'Active'];
        
        for(Agency__c agency : agencyList){
            for(Agency_Member__c agencyMember : agency.Agency_Members__r){
                if(agencyMember.User__r.IsActive){
                    subProducerProducerId.put(agencyMember.User__c, agencyMember.Primary_Producer__c);
                }               
            }
        }
        
        List<AccountShare> accountShareList = new List<AccountShare>();
        
        for(Account account : scope){
            Id accountOwnerId = account.OwnerId;
            Id producerId = subProducerProducerId.get(accountOwnerId);
            if(producerId != null){
                accountShareList.add(new AccountShare(
                	AccountId = account.Id,
                   	UserOrGroupId = producerId,
                    AccountAccessLevel = 'Edit',
                    OpportunityAccessLevel = 'Edit',
                    RowCause = 'Manual'
                ));
            }
        }
        
        if(accountShareList.size() > 0){
            insert accountShareList;
        }
    }
    
    public void finish(Database.BatchableContext bc){
        
  	}
}