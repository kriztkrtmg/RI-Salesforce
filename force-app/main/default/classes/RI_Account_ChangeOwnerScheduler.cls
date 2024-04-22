public class RI_Account_ChangeOwnerScheduler implements Database.Batchable<sObject>, Schedulable {
    User verunaAdminUser = [SELECT Id FROM User WHERE Name = 'Veruna Admin'];
    User unclaimedAccountUser = [SELECT Id FROM User WHERE Name = 'Unclaimed Account'];

    public Database.QueryLocator start(Database.BatchableContext batchableContext) {
        Date effectiveDateThreshold = System.today().addDays(-10);
        Set <Id> accountIds = new Set <Id> ();
        if (verunaAdminUser != null && unclaimedAccountUser != null) {
            for (AggregateResult ar: [SELECT VRNA__Account__c FROM VRNA__Policy__c
                WHERE VRNA__Effective_Date__c < :effectiveDateThreshold
                AND OwnerId = :unclaimedAccountUser.Id
                GROUP BY VRNA__Account__c
            ]) {
            accountIds.add((Id) ar.get('VRNA__Account__c'));
            }
        }

        String query = 'SELECT Id, OwnerId FROM Account WHERE Id IN :accountIds';
        return Database.getQueryLocator(query);
    }

    public void execute(Database.BatchableContext batchableContext, List <Account> accounts) {
        List <Account> accountsToUpdate = new List <Account> ();
        if (verunaAdminUser.Id != null && unclaimedAccountUser.Id != null) {
            for (Account account: accounts) {
                account.OwnerId = verunaAdminUser.Id;
                accountsToUpdate.add(account);
            }
        }

        if (!accountsToUpdate.isEmpty()) {
            List <Database.SaveResult> updateResults = Database.update(accountsToUpdate, false);
            Logger.info('RI_Account_ChangeOwner Batch');
            Logger.info(JSON.serialize(updateResults));
            Logger.saveLog();
        }
    }

    public void finish(Database.BatchableContext batchableContext) {
        Logger.info('RI_Account_ChangeOwner Batch Completed');
        Logger.saveLog();
    }

    public void execute(SchedulableContext schedulableContext) {
        Database.executeBatch(this);
    }
}