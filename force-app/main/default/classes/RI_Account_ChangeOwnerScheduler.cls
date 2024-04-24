public class RI_Account_ChangeOwnerScheduler implements Database.Batchable<sObject>, Schedulable {
    private static final Integer DAYS_THRESHOLD = -10;
    private User verunaAdminUser;
    private User unclaimedAccountUser;

    public RI_Account_ChangeOwnerScheduler() {
        verunaAdminUser = [SELECT Id FROM User WHERE Name = 'Veruna Admin' LIMIT 1];
        unclaimedAccountUser = [SELECT Id FROM User WHERE Name = 'Unclaimed Account' LIMIT 1];
    }

    public Database.QueryLocator start(Database.BatchableContext batchableContext) {
        Set<Id> scopeAccountIds = new Set<Id>();

        if (verunaAdminUser != null && unclaimedAccountUser != null) {
            Date effectiveDateThreshold = System.today().addDays(DAYS_THRESHOLD);
            Set<Id> unclaimedUserOwnedAccountIds = getUnclaimedUserOwnedAccountIds();

            if (!unclaimedUserOwnedAccountIds.isEmpty()) {
                Map<Id, List<VRNA__Policy__c>> accountPolicyMap = getAccountPolicyMap(unclaimedUserOwnedAccountIds);

                for (Id accountId : accountPolicyMap.keySet()) {
                    if (isEligibleForOwnerChange(accountPolicyMap.get(accountId), effectiveDateThreshold)) {
                        scopeAccountIds.add(accountId);
                    }
                }
            }
        }

        String query = 'SELECT Id, OwnerId FROM Account WHERE Id IN :scopeAccountIds';
        return Database.getQueryLocator(query);
    }

    private Set<Id> getUnclaimedUserOwnedAccountIds() {
        Set<Id> accountIds = new Set<Id>();
        if (unclaimedAccountUser != null) {
            List<Account> unclaimedUserOwnedAccounts = [SELECT Id FROM Account WHERE OwnerId = :unclaimedAccountUser.Id];
            for (Account acc : unclaimedUserOwnedAccounts) {
                accountIds.add(acc.Id);
            }
        }
        return accountIds;
    }

    private Map<Id, List<VRNA__Policy__c>> getAccountPolicyMap(Set<Id> accountIds) {
        Map<Id, List<VRNA__Policy__c>> accountPolicyMap = new Map<Id, List<VRNA__Policy__c>>();
        List<VRNA__Policy__c> policies = [SELECT Id, OwnerId, VRNA__Effective_Date__c, VRNA__Account__c FROM VRNA__Policy__c WHERE VRNA__Account__c IN :accountIds];
        
        for (VRNA__Policy__c policy : policies) {
            if (!accountPolicyMap.containsKey(policy.VRNA__Account__c)) {
                accountPolicyMap.put(policy.VRNA__Account__c, new List<VRNA__Policy__c>());
            }
            accountPolicyMap.get(policy.VRNA__Account__c).add(policy);
        }
        
        return accountPolicyMap;
    }

    private Boolean isEligibleForOwnerChange(List<VRNA__Policy__c> policies, Date effectiveDateThreshold) {
        for (VRNA__Policy__c policy : policies) {
            if (policy.VRNA__Effective_Date__c >= effectiveDateThreshold || 
                (policy.OwnerId != verunaAdminUser.Id && policy.OwnerId != unclaimedAccountUser.Id)) {
                return false;
            }
        }
        return true;
    }

    public void execute(Database.BatchableContext batchableContext, List<Account> accounts) {
        List<Account> accountsToUpdate = new List<Account>();
        for (Account account : accounts) {
            account.OwnerId = verunaAdminUser.Id;
            accountsToUpdate.add(account);
        }

        if (!accountsToUpdate.isEmpty()) {
            List<Database.SaveResult> updateResults = Database.update(accountsToUpdate, false);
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