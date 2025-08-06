public class RI_PayableBatch implements Database.Batchable<sObject>{

    public Database.QueryLocator start(Database.BatchableContext batchableContext){
        
     String query = 'SELECT ' + getFields() + ' FROM AcctSeed__Account_Payable__c Limit 10';

        return Database.getQueryLocator(query);
    }

    public void execute(Database.BatchableContext batchableContext, List<AcctSeed__Account_Payable__c> payables){
        
        for (AcctSeed__Account_Payable__c payable : payables){
           System.debug('test : ' + payable);
        }
         /*   List<Database.SaveResult> updateResults = Database.update (policiesToUpdate, false);
            Logger.info('PolicyRemarketBatch Batch');
            Logger.info(JSON.serialize(insertResults));
            Logger.info(JSON.serialize(updateResults));
        
        Logger.saveLog();*/
    }

    public void finish(Database.BatchableContext batchableContext){
        Logger.info('RI_PayableBatch Batch completed');
        Logger.saveLog();
    }
    
    private String getFields(){
        return 'Id, AcctSeed__Paid_Amount__c , AcctSeed__Balance__c ';
    }

}