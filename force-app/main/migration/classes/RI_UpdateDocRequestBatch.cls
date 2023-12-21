@SuppressWarnings('PMD.CognitiveComplexity, PMD.NcssMethodCount, PMD.VariableNamingConventions, PMD.ExcessivePublicCount, PMD.EmptyStatementBlock')
public class RI_UpdateDocRequestBatch implements Database.Batchable<SObject>, Database.Stateful {

    public final String query;

    public RI_UpdateDocRequestBatch() {
        // Construct the query to fetch the relevant records
        query = 'SELECT Id, Policy__c, Legacy_OpportunityId__c FROM Document_Request__c where Legacy_OpportunityId__c != null';
    }

    public Database.QueryLocator start(Database.BatchableContext BC) {
        // Start the batch job by querying the data
        return Database.getQueryLocator(query);
    }

    public void execute(Database.BatchableContext BC, List<Document_Request__c> scope) {
        // Map to store Legacy_OpportunityId__c and corresponding Policy__c Id
        Map<String, Id> opportunityIdToPolicyIdMap = new Map<String, Id>();
        Set<String> Legacy_OpportunityIds = new Set<String>();

        // Query the related Document_Request__c records
        for (Document_Request__c docRequest : scope) {
            Legacy_OpportunityIds.add(docRequest.Legacy_OpportunityId__c);
        }

        // Populate the Policy__c Id in the map
        for (VRNA__Policy__c policy : [SELECT Id, Legacy_OpportunityId__c FROM VRNA__Policy__c WHERE Legacy_OpportunityId__c IN :Legacy_OpportunityIds]) {
            opportunityIdToPolicyIdMap.put(policy.Legacy_OpportunityId__c, policy.Id);
        }

        // Update the Document_Request__c records
        List<Document_Request__c> updates = new List<Document_Request__c>();
        for (Document_Request__c docRequest : [SELECT Id, Legacy_OpportunityId__c FROM Document_Request__c WHERE Legacy_OpportunityId__c IN :opportunityIdToPolicyIdMap.keySet()]) {
            docRequest.Policy__c = opportunityIdToPolicyIdMap.get(docRequest.Legacy_OpportunityId__c);
            updates.add(docRequest);
        }

        // Perform the update without using DML in a loop
        if (!updates.isEmpty()) {
            update updates;
        }
    }

    // Optionally implement any post-processing logic
    public void finish(Database.BatchableContext BC) {
        // Optionally implement any post-processing logic
    }
}