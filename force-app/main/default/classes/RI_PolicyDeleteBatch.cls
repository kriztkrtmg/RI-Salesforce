public class RI_PolicyDeleteBatch implements Database.Batchable<sObject> {

    private List<Id> policyIds;

    public RI_PolicyDeleteBatch(List<Id> policyIds) {
        this.policyIds = policyIds;
    }
    
    public Database.QueryLocator start(Database.BatchableContext batchableContext) {
        String query = 'SELECT Id FROM VRNA__Policy__c WHERE Id IN :policyIds';
        return Database.getQueryLocator(query);
    }

    public void execute(Database.BatchableContext batchableContext, List<VRNA__Policy__c> policies) {
        List<VRNA__Policy__c> policiesToDelete = new List<VRNA__Policy__c>();

        for (VRNA__Policy__c policy : policies) {
            policiesToDelete.add(policy);
        }
        
        if(!policiesToDelete.isEmpty()){
            List<Database.DeleteResult> deleteResults = Database.delete(policiesToDelete, false);
            Logger.info('RI_PolicyDelete Batch');
            Logger.info(JSON.serialize(deleteResults));
            Logger.saveLog();
        }
    }

    public void finish(Database.BatchableContext batchableContext) {
        Logger.info('RI_PolicyDelete Batch completed');
        Logger.saveLog();
    }
}