public class RI_TaskCSRtoAMBatch  implements Database.Batchable<sObject>, Database.AllowsCallouts {
    public Database.QueryLocator start(Database.BatchableContext batchableContext){
		String query = 'SELECT Id, OwnerId, WhatId FROM Task WHERE Owner.Name = \'CSR Queue\' AND WhatId != null';
        return Database.getQueryLocator(query);
    }

    public void execute(Database.BatchableContext batchableContext, List<Task> tasks){
        
        Map<Id, VRNA__Policy__c> policyMaps = new Map<Id, VRNA__Policy__c>();

        List<Id> recordIds = new List<Id>();
        
        List<Task> tasksToUpdate = new List<Task>();

        
        for (Task task : tasks){
            recordIds.add(task.WhatId);
        }
        
        if(!recordIds.isEmpty()){
            policyMaps = new Map<Id, VRNA__Policy__c>([SELECT Id, Name, VRNA__Account_Manager__c FROM VRNA__Policy__c WHERE Id IN :recordIds]);
        }
        
        if(!policyMaps.isEmpty()){
            for (Task task : tasks){
                Id accountManagerId = policyMaps.get(task.WhatId).VRNA__Account_Manager__c;
                if(accountManagerId != null){
                    task.OwnerId = accountManagerId;
                    tasksToUpdate.add(task);  
                }
        	}  
        }

        if(!tasksToUpdate.isEmpty()){
            update tasksToUpdate;        
        }
    }

    public void finish(Database.BatchableContext batchableContext){
        Logger.info('RI_TaskCSRtoAMBatch Batch completed');
        Logger.saveLog();
    }
}