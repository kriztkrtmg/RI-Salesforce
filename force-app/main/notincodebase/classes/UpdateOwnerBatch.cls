public class UpdateOwnerBatch implements Database.Batchable<SObject> {
    
    // Variable to store the new owner Id
    private Id newOwnerId;

    // 1. Start method: Defines the scope of the records to be processed
    public Database.QueryLocator start(Database.BatchableContext BC) {
        // Query to select the records (e.g., Policy) that need ownership updated
        String query = 'SELECT Id FROM VRNA__Policy__c WHERE VRNA__Branch__c = \'Janus Insurance Group\'';
        return Database.getQueryLocator(query);
    }
    
    // 2. Execute method: Runs the logic for each batch of records
    public void execute(Database.BatchableContext BC, List<VRNA__Policy__c> scope) {
        // Ensure the UserId is already set in the start() method
        if (newOwnerId == null) {
            // Retrieve the User record by email (only once for the batch)
            User UserRecord = [SELECT Id FROM User WHERE Email = 'tea.norbech@renegadeinsurance.com' LIMIT 1];
            newOwnerId = UserRecord.Id;
        }
        
        // Loop through each record in the scope (the current batch of records)
        for (VRNA__Policy__c pol : scope) {
            pol.OwnerId = newOwnerId;  // Set the new owner ID
        }
        
        update scope;
    }
    
    // 3. Finish method: Performs any post-processing operations (optional)
    public void finish(Database.BatchableContext BC) {
    }
}