@SuppressWarnings( 'PMD.CognitiveComplexity, PMD.NcssMethodCount, PMD.AvoidDeeplyNestedIfStmts' )
public class RI_TaskCSRtoAMBatch implements Database.Batchable<sObject>, Database.AllowsCallouts {
    public Database.QueryLocator start(Database.BatchableContext batchableContext){
		String query = 'SELECT Id, OwnerId, WhatId FROM Task WHERE Owner.Name = \'CSR Queue\' AND WhatId != null';
        return Database.getQueryLocator(query);
    }

    public void execute(Database.BatchableContext batchableContext, List<Task> tasks){
        
        Map<Id, VRNA__Policy__c> policyMaps = new Map<Id, VRNA__Policy__c>();
        
        Map<Id, VRNA__Change_Request_Endorsement__c> endorsementMaps = new Map<Id, VRNA__Change_Request_Endorsement__c>();
        
        Map<Id, VRNA__Policy__c> policyEndorsementMaps = new Map<Id, VRNA__Policy__c>();

        List<Id> recordIds = new List<Id>();
        
        List<Id> policyIds = new List<Id>();
        
        List<Task> tasksToUpdate = new List<Task>();
        
        for (Task task : tasks){
            recordIds.add(task.WhatId);
        }
        
        if(!recordIds.isEmpty()){
            policyMaps = new Map<Id, VRNA__Policy__c>([SELECT Id, Name, VRNA__Account_Manager__c FROM VRNA__Policy__c WHERE Id IN :recordIds]);
            endorsementMaps = new Map<Id, VRNA__Change_Request_Endorsement__c>([SELECT Id, Name, VRNA__Policy__c FROM VRNA__Change_Request_Endorsement__c WHERE Id IN :recordIds]);
        }
        
        for (VRNA__Change_Request_Endorsement__c endorsement : endorsementMaps.Values()){
            policyIds.add(endorsement.VRNA__Policy__c);
        }
        
        if(!policyIds.isEmpty()){
            policyEndorsementMaps = new Map<Id, VRNA__Policy__c>([SELECT Id, Name, VRNA__Account_Manager__c FROM VRNA__Policy__c WHERE Id IN :policyIds]);
        }
        
        for (Task task : tasks){
            Id accountManagerId = null;
            if(!policyMaps.isEmpty()){
                VRNA__Policy__c policy = policyMaps.get(task.WhatId);
                if(policy != null){
                    accountManagerId = policy.VRNA__Account_Manager__c;
                    if(accountManagerId != null){
                        task.OwnerId = accountManagerId;
                        tasksToUpdate.add(task);
                    }
                }
            } else {
                if(!endorsementMaps.isEmpty()){
                    VRNA__Change_Request_Endorsement__c endorsement = endorsementMaps.get(task.WhatId);
                    if(endorsement != null && endorsement.VRNA__Policy__c != null){
                        VRNA__Policy__c endorsementPolicy = policyEndorsementMaps.get(endorsement.VRNA__Policy__c);
                        if(endorsementPolicy != null && endorsementPolicy.VRNA__Account_Manager__c != null){
                            accountManagerId = endorsementPolicy.VRNA__Account_Manager__c;
                            if(accountManagerId != null){
                                task.OwnerId = accountManagerId;
                                tasksToUpdate.add(task);
                            }
                        }
                    }
                }
            }
        }
        
        if(!tasksToUpdate.isEmpty()){
            List<Database.SaveResult> updateResults = Database.update(tasksToUpdate, false);

            Logger.info('RI_TaskCSRtoAMBatch Batch');
            Logger.info(JSON.serialize(updateResults));
            Logger.saveLog();       
        }
    }

    public void finish(Database.BatchableContext batchableContext){
        Logger.info('RI_TaskCSRtoAMBatch Batch completed');
        Logger.saveLog();
    }
}