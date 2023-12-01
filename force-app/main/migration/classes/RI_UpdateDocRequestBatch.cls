@SuppressWarnings( 'PMD.CognitiveComplexity,PMD.NcssMethodCount, PMD.VariableNamingConventions, PMD.ExcessivePublicCount, PMD.EmptyStatementBlock' )
public class RI_UpdateDocRequestBatch implements Database.Batchable<SObject>, Database.Stateful {

    public final String query;

    public RI_UpdateDocRequestBatch() {
        // Construct the query to fetch the relevant records
        query = 'SELECT Id, Legacy_OpportunityId__c FROM VRNA__Policy__c WHERE Legacy_OpportunityId__c != null';
    }

    public Database.QueryLocator start(Database.BatchableContext BC) {
        // Start the batch job by querying the data
        return Database.getQueryLocator(query);
    }

    public void execute(Database.BatchableContext BC, List<VRNA__Policy__c> scope) {
        // Map to store Legacy_OpportunityId__c and corresponding Policy__c Id
        Map<String, Id> opportunityIdToPolicyIdMap = new Map<String, Id>();

        // Query the related Document_Request__c records
        for (Document_Request__c docRequest : [SELECT Id, Legacy_OpportunityId__c FROM Document_Request__c WHERE Legacy_OpportunityId__c IN :opportunityIdToPolicyIdMap.keySet()]) {
            if (docRequest.Legacy_OpportunityId__c != null){
            opportunityIdToPolicyIdMap.put(docRequest.Legacy_OpportunityId__c, null);
            }
        }

        // Populate the Policy__c Id in the map
        for (VRNA__Policy__c policy : scope) {
            if (opportunityIdToPolicyIdMap.containsKey(policy.Legacy_OpportunityId__c)) {
                opportunityIdToPolicyIdMap.put(policy.Legacy_OpportunityId__c, policy.Id);
            }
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

    public void finish(Database.BatchableContext BC) {
        // Optionally implement any post-processing logic
    }
}