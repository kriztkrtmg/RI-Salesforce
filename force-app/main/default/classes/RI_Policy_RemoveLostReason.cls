public without sharing class RI_Policy_RemoveLostReason implements Database.Batchable<sObject>, Schedulable {
    public Database.QueryLocator start(Database.BatchableContext batchableContext) {
        String query =
            'SELECT Id, Lost_Reason__c, ' +
            '(SELECT VRNA__Type__c FROM VRNA__Change_Requests_Endorsements__r WHERE CreatedDate >= YESTERDAY ORDER BY CreatedDate DESC LIMIT 1) ' +
            'FROM VRNA__Policy__c ' +
            'WHERE Lost_Reason__c != null ' +
            'AND VRNA__Status__c NOT IN (\'Not Written (Not Sold)\', \'Pending Cancellation\', \'Cancelled\', \'Flat Cancelled\')';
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
                    policy.Lost_Reason__c = null;
                    policy.Detailed_Lost_Reason__c = null;
                    policiesToUpdate.add(policy);
                }
            }
            if (!policiesToUpdate.isEmpty()) {
                List<Database.SaveResult> updateResults = Database.update(policiesToUpdate, false);
                Logger.info(JSON.serialize(updateResults));
                Logger.info('RI_Policy_RemoveLostReason Batch');
                Logger.saveLog();
            }
        }
    }

    public void finish(Database.BatchableContext batchableContext) {
        Logger.info('RI_Policy_RemoveLostReason Batch Completed');
        Logger.saveLog();
    }

    public void execute(SchedulableContext schedulableContext) {
        Database.executeBatch(this);
    }
}
