public without sharing class RI_Policy_RemoveCancellationDate implements Database.Batchable<sObject>, Schedulable {
    public Database.QueryLocator start(Database.BatchableContext batchableContext) {
        String query =
            'SELECT Id, VRNA__Cancellation_Date__c, ' +
            '(SELECT VRNA__Type__c FROM VRNA__Change_Requests_Endorsements__r WHERE CreatedDate >= YESTERDAY ORDER BY CreatedDate DESC LIMIT 1) ' +
            'FROM VRNA__Policy__c ' +
            'WHERE VRNA__Cancellation_Date__c != null ' +
            'AND VRNA__Status__c NOT IN (\'Cancelled\', \'Pending Cancellation\')';
        return Database.getQueryLocator(query);
    }

    public void execute(Database.BatchableContext batchableContext, List<VRNA__Policy__c> policies) {
        List<VRNA__Policy__c> policiesToUpdate = new List<VRNA__Policy__c>();
        if (!policies.isEmpty()) {
            for (VRNA__Policy__c policy : policies) {
                if (
                    !policy.VRNA__Change_Requests_Endorsements__r.isEmpty() &&
                    policy.VRNA__Change_Requests_Endorsements__r[0].VRNA__Type__c == 'Reinstatement'
                ) {
                    policy.VRNA__Cancellation_Date__c = null;
                    policiesToUpdate.add(policy);
                }
            }
            if (!policiesToUpdate.isEmpty()) {
                List<Database.SaveResult> updateResults = Database.update(policiesToUpdate, false);
                Logger.info(JSON.serialize(updateResults));
                Logger.info('RI_Policy_RemoveCancellationDate Batch');
                Logger.saveLog();
            }
        }
    }

    public void finish(Database.BatchableContext batchableContext) {
        Logger.info('RI_Policy_RemoveCancellationDate Batch Completed');
        Logger.saveLog();
    }

    public void execute(SchedulableContext schedulableContext) {
        Database.executeBatch(this);
    }
}
