public class RI_CarrierLibrary_DeleteBatch implements Database.Batchable<sObject> {
    
    public Database.QueryLocator start(Database.BatchableContext batchableContext) {
        String query = 'SELECT Id FROM Carrier_Library__c';
        return Database.getQueryLocator(query);
    }

    public void execute(Database.BatchableContext batchableContext, List<Carrier_Library__c> carrierLibraries) {
        List<Carrier_Library__c> carrierLibrariesToDelete = new List<Carrier_Library__c>();

        for (Carrier_Library__c carrierLibrary : carrierLibraries) {
            carrierLibrariesToDelete.add(carrierLibrary);
        }
        
        if(!carrierLibrariesToDelete.isEmpty()){
            List<Database.DeleteResult> deleteResults = Database.delete(carrierLibrariesToDelete, false);
            Logger.info(JSON.serialize(deleteResults));
            Logger.saveLog();
        }
    }

    public void finish(Database.BatchableContext batchableContext) {
        Logger.info('RI_CarrierLibrary_DeleteBatch Batch completed');
        Logger.saveLog();
    }
}