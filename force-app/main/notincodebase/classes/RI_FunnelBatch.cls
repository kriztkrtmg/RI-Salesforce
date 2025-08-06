global class RI_FunnelBatch implements Database.Batchable<sObject>, Database.AllowsCallouts {

    global Database.QueryLocator start(Database.BatchableContext BC) {
        String query = 'SELECT Id, VRNA__Status__c FROM VRNA__Policy__c WHERE VRNA__Status__c IN (\'Renewal Quote\', \'Submission to Carrier(s)\', \'Information Gathering\') AND RecordType.Name IN (\'Remarket PL\')';
        return Database.getQueryLocator(query);
    }

    global void execute(Database.BatchableContext BC, List<VRNA__Policy__c> scope) {
        List<VRNA__Policy__c> recordsToUpdate = new List<VRNA__Policy__c>();
        
        for (VRNA__Policy__c record : scope) {
            if (record.VRNA__Status__c == 'Renewal Quote' || record.VRNA__Status__c == 'Submission to Carrier(s)') {
                record.VRNA__Status__c = 'Proposal';
            } else if (record.VRNA__Status__c == 'Information Gathering') {
                record.VRNA__Status__c = 'Pre-Renewal';
            }
            
            recordsToUpdate.add(record);
        }
        
        if(!recordsToUpdate.isEmpty()){
            
            List<Database.SaveResult> updateResults = Database.update(recordsToUpdate, false);

            //Logger.info('RI_PolicyUpdateAgentOfRecordBatch Batch');
            Logger.info(JSON.serialize(updateResults));
            Logger.saveLog();
        }
    }

    global void finish(Database.BatchableContext BC) {
        System.debug('Batch job finished successfully.');
    }
}