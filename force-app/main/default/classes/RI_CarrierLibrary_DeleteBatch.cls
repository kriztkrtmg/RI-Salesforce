public class RI_CarrierLibrary_DeleteBatch implements Database.Batchable<sObject> {
    
    public Database.QueryLocator start(Database.BatchableContext batchableContext) {
        String query = 'SELECT Id FROM Carrier_Library__c';
        return Database.getQueryLocator(query);
    }

    public void execute(Database.BatchableContext batchableContext, List<Carrier_Library__c> carrierLibraries) {
        if(!carrierLibraries.isEmpty()){
            List<Database.DeleteResult> deleteResults = Database.delete(carrierLibraries, false);
            Logger.info(JSON.serialize(deleteResults));
            Logger.saveLog();
        }
    }

    public void finish(Database.BatchableContext batchableContext) {
        Logger.info('RI_CarrierLibrary_DeleteBatch Batch completed');
        Logger.saveLog();
    }
}