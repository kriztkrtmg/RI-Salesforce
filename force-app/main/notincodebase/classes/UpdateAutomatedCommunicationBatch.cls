public class UpdateAutomatedCommunicationBatch implements Database.Batchable<SObject> {
    
    // Start method: Defines the scope of the records to be processed.
    public Database.QueryLocator start(Database.BatchableContext bc) {
        // Query accounts where Branch__c is 'Durbin Creek Insurance'
        return Database.getQueryLocator([
            SELECT Id, Automated_Insured_Communication__c 
            FROM Account 
            WHERE Branch__c = 'Durbin Creek Insurance'
        ]);
    }
    
    // Execute method: Updates the Automated_Insured_Communication__c field.
    public void execute(Database.BatchableContext bc, List<Account> scope) {
        for (Account acc : scope) {
            acc.Automated_Insured_Communication__c = false;
        }
        
        // Update the accounts in bulk
        if (!scope.isEmpty()) {
            update scope;
        }
    }
    
    // Finish method: Optionally, you can use this method to send notifications or perform any post-processing.
    public void finish(Database.BatchableContext bc) {
        // This method is optional and can be left empty for now.
        // You could send an email notification or log the completion.
    }
}