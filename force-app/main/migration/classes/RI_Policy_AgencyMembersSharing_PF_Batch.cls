@SuppressWarnings('PMD.EmptyStatementBlock')
public with sharing class RI_Policy_AgencyMembersSharing_PF_Batch implements Database.Batchable<SObject>{

    public Database.QueryLocator start(Database.BatchableContext bc){
        String query = 'SELECT Id, OwnerId FROM VRNA__Policy__c';
        return Database.getQueryLocator(query);
  	}
    
    public void execute(Database.BatchableContext bc, List<VRNA__Policy__c> scope){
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
        
        List<VRNA__Policy__Share> policyShareList = new List<VRNA__Policy__Share>();
        
        for(VRNA__Policy__c policy : scope){
            Id policyOwnerId = policy.OwnerId;
            Id producerId = subProducerProducerId.get(policyOwnerId);
            if(producerId != null){
                policyShareList.add(new VRNA__Policy__Share(
                	ParentId = policy.Id,
                   	UserOrGroupId = producerId,
                    AccessLevel = 'Edit',
                    RowCause = 'Manual'
                ));
            }
        }
        
        if(policyShareList.size() > 0){
            insert policyShareList;
        }
    }
    
    public void finish(Database.BatchableContext bc){
        
  	}
}