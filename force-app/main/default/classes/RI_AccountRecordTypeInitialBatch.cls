public class RI_AccountRecordTypeInitialBatch implements Database.Batchable<sObject>, Database.AllowsCallouts {

    public Database.QueryLocator start(Database.BatchableContext batchableContext){
        String query = 'SELECT VRNA__Record_Type_Name__c, Record_Type_Initial__c FROM Account WHERE Record_Type_Initial__c = null';
        return Database.getQueryLocator(query);
    }

    public void execute(Database.BatchableContext batchableContext, List<Account> accounts){
        List<Account> accountsToUpdate = new List<Account>();
        for (Account account : accounts){
            account.Record_Type_Initial__c = account.VRNA__Record_Type_Name__c.split(' ')[0];
            accountsToUpdate.add(account);
        }
        if (!accountsToUpdate.isEmpty()){
            List<Database.SaveResult> updateResults = Database.update (accountsToUpdate, false);

            Logger.info('RI_AccountRecordTypeInitialBatch Batch');
            Logger.info(JSON.serialize(updateResults));
            Logger.saveLog();
        }
    }
    
    public void finish(Database.BatchableContext batchableContext){
        Logger.info('RI_AccountRecordTypeInitialBatch Batch completed');
        Logger.saveLog();
    }
}