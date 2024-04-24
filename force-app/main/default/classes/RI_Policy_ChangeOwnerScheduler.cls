public class RI_Policy_ChangeOwnerScheduler implements Database.Batchable<sObject>, Schedulable {
    User verunaAdminUser = [SELECT Id FROM User WHERE Name = 'Veruna Admin'];
    User unclaimedAccountUser = [SELECT Id FROM User WHERE Name = 'Unclaimed Account'];

    public Database.QueryLocator start(Database.BatchableContext batchableContext) {
        Id unclaimedAccountUserId;
        Date effectiveDateThreshold = System.today().addDays(-10);

        if (verunaAdminUser != null && unclaimedAccountUser != null){
            unclaimedAccountUserId = unclaimedAccountUser.Id;
        }
        String query =
            'SELECT Id, OwnerId, VRNA__Effective_Date__c FROM VRNA__Policy__c ' +
            'WHERE VRNA__Effective_Date__c < :effectiveDateThreshold ' +
            'AND OwnerId = :unclaimedAccountUserId';
        return Database.getQueryLocator(query);
    }

    public void execute(Database.BatchableContext batchableContext, List <VRNA__Policy__c> policies) {
        List <VRNA__Policy__c> policiesToUpdate = new List <VRNA__Policy__c> ();
        if (verunaAdminUser.Id != null && unclaimedAccountUser.Id != null) {
            for (VRNA__Policy__c policy: policies) {
                policy.OwnerId = verunaAdminUser.Id;
                policiesToUpdate.add(policy);
            }
            if (!policiesToUpdate.isEmpty()) {
                List <Database.SaveResult> updateResults = Database.update(policiesToUpdate, false);
                Logger.info('RI_Policy_ChangeOwner Batch');
                Logger.info(JSON.serialize(updateResults));
                Logger.saveLog();
            }
        }
    }

    public void finish(Database.BatchableContext batchableContext) {
        Logger.info('RI_Policy_ChangeOwner Batch Completed');
        Logger.saveLog();
    }

    public void execute(SchedulableContext schedulableContext) {
        Database.executeBatch(this);
    }
}