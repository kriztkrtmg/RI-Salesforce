@SuppressWarnings( 'PMD.CognitiveComplexity,PMD.NcssMethodCount, PMD.VariableNamingConventions, PMD.ExcessivePublicCount, PMD.EmptyStatementBlock' )
public class RI_UpdateOutreachAccountBatch implements Database.Batchable<sObject>, Database.Stateful {

    Map<String, Id> accountMap = new Map<String, Id>();
    List<Outreach__c> updates = new List<Outreach__c>();

    public Database.QueryLocator start(Database.BatchableContext bc) {
        // Query for the records you want to update
        String query = 'SELECT Id, Legacy_OutreachId__c FROM Account WHERE Legacy_OutreachId__c != null';
        System.debug('Start query: ' + query);
        return Database.getQueryLocator(query);
    }

    public void execute(Database.BatchableContext bc, List<Account> scope) {
        System.debug('Executing batch with scope size: ' + scope.size());

        // Populate the accountMap with Account records based on Legacy_OutreachId__c
        for (Account acc : scope) {
            if(acc.Legacy_OutreachId__c != null){
            accountMap.put(acc.Legacy_OutreachId__c, acc.Id);
            }
        }
        System.debug('Account Maps created'); // Add a debug statement

        // Outreach Ids in Scope
        Set<String> OutreachIds = new Set<String>();
        for (Account account : scope) {
            if(account.Legacy_OutreachId__c != null){
            OutreachIds.add(account.Legacy_OutreachId__c);
            }
        }
        System.debug('Outreach Ids in scope: ' + OutreachIds); // Add a debug statement

        // Query for the corresponding Outreach__c records based on Legacy_OutreachId__c
        List<Outreach__c> outreachRecords = [SELECT Account__c, Legacy_OutreachId__c FROM Outreach__c WHERE Legacy_OutreachId__c IN :OutreachIds];
        //System.debug('Queried Outreach__c records: ' + outreachRecords);

        // Iterate through the queried Outreach__c records
        for (Outreach__c outreachRecord : outreachRecords) {
            if (accountMap.containsKey(outreachRecord.Legacy_OutreachId__c)) {
                outreachRecord.Account__c = accountMap.get(outreachRecord.Legacy_OutreachId__c);
                System.debug('Updated Outreach__c record with Account Id: ' + outreachRecord.Account__c);
            } else {
                System.debug('No matching Account found for Legacy_OutreachId__c: ' + outreachRecord.Legacy_OutreachId__c);
            }

            // Add the updated Outreach__c record to the list
            updates.add(outreachRecord);
        }
        if (!updates.isEmpty()) {
            update updates;
            System.debug('Updated ' + updates.size() + ' Outreach__c records.');
        } else {
            System.debug('No Outreach__c records to update.');
        }
    }

    public void finish(Database.BatchableContext bc) {
        // Update the Outreach__c records
        
    }
}