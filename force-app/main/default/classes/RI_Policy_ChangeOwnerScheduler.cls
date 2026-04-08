/**
 * Batch/Schedulable job that reassigns policy ownership from the "Unclaimed Account"
 * user to the "Veruna Admin" user for policies whose effective date exceeds the threshold.
 */
public class RI_Policy_ChangeOwnerScheduler implements Database.Batchable<sObject>, Schedulable {
    User verunaAdminUser;
    User unclaimedAccountUser;

    {
        List<User> admins = [SELECT Id FROM User WHERE Name = 'Veruna Admin' AND IsActive = TRUE LIMIT 1];
        verunaAdminUser = admins.isEmpty() ? null : admins[0];
        List<User> unclaimed = [SELECT Id FROM User WHERE Name = 'Unclaimed Account' AND IsActive = TRUE LIMIT 1];
        unclaimedAccountUser = unclaimed.isEmpty() ? null : unclaimed[0];
    }

    /**
     * Returns policies owned by the unclaimed account user with effective dates older than the threshold.
     * @param batchableContext The batch context provided by the platform.
     * @return A QueryLocator for the matching policies.
     */
    public Database.QueryLocator start(Database.BatchableContext batchableContext) {
        Id unclaimedAccountUserId;
        Date effectiveDateThreshold = System.today().addDays(-10);

        if (verunaAdminUser != null && unclaimedAccountUser != null) {
            unclaimedAccountUserId = unclaimedAccountUser.Id;
        }
        String query =
            'SELECT Id, OwnerId FROM VRNA__Policy__c ' +
            'WHERE VRNA__Effective_Date__c < :effectiveDateThreshold ' +
            'AND OwnerId = :unclaimedAccountUserId';
        return Database.getQueryLocator(query);
    }

    /**
     * Reassigns each policy's owner from the unclaimed account user to the Veruna Admin user.
     * @param batchableContext The batch context provided by the platform.
     * @param policies The batch of policies to process.
     */
    public void execute(Database.BatchableContext batchableContext, List<VRNA__Policy__c> policies) {
        List<VRNA__Policy__c> policiesToUpdate = new List<VRNA__Policy__c>();
        if (verunaAdminUser.Id != null && unclaimedAccountUser.Id != null && !policies.isEmpty()) {
            for (VRNA__Policy__c policy : policies) {
                policy.OwnerId = verunaAdminUser.Id;
                policiesToUpdate.add(policy);
            }
            if (!policiesToUpdate.isEmpty()) {
                List<Database.SaveResult> updateResults = Database.update(policiesToUpdate, false);
                Logger.info('RI_Policy_ChangeOwner Batch');
                Logger.info(JSON.serialize(updateResults));
                Logger.saveLog();
            }
        }
    }

    /**
     * Logs batch completion.
     * @param batchableContext The batch context provided by the platform.
     */
    public void finish(Database.BatchableContext batchableContext) {
        Logger.info('RI_Policy_ChangeOwner Batch Completed');
        Logger.saveLog();
    }

    /**
     * Schedulable entry point that starts the batch job.
     * @param schedulableContext The schedulable context provided by the platform.
     */
    public void execute(SchedulableContext schedulableContext) {
        Database.executeBatch(this);
    }
}
