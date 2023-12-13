@SuppressWarnings( 'PMD.EmptyStatementBlock' )
/**
 * @author : Sudin Joshi
 * @date : 2023/12/11
 */
public with sharing class RI_PolicySharingAccountOwner_Batch implements Database.Batchable<SObject>{

    public Database.QueryLocator start(Database.BatchableContext bc){
        String query = 'SELECT Id, OwnerId, VRNA__Account__c, VRNA__Account__r.OwnerId FROM VRNA__Policy__c';
        return Database.getQueryLocator(query);
    }
    
    public void execute(Database.BatchableContext bc, List<VRNA__Policy__c> scope){
        
        List<VRNA__Policy__Share> policyShareList = new List<VRNA__Policy__Share>();
        
        for(VRNA__Policy__c policy : scope){
            if(policy.OwnerId != policy.VRNA__Account__r.OwnerId){
                policyShareList.add(new VRNA__Policy__Share(
                	ParentId = policy.Id,
                    UserOrGroupId = policy.VRNA__Account__r.OwnerId,
                    RowCause = 'Manual',
                    AccessLevel = 'Edit'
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