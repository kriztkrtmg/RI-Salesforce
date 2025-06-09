/**
 * @description Batch and Schedulable class for managing Account ownership changes.
 * This class handles the automatic transfer of Account ownership from 'Unclaimed Account' user
 * to 'Veruna Admin' user based on policy effective dates and ownership criteria.
 * 
 * @author            : Ranjan Koirala
 * @group             : Account Management
 * @last modified on  : 06-08-2025
 * @last modified by  : Arijeet
**/
public class RI_Account_ChangeOwnerScheduler implements Database.Batchable<sObject>, Schedulable {
    
    private static final Integer DAYS_THRESHOLD = -10;
    private User verunaAdminUser;
    private User unclaimedAccountUser;

    /**
     * @description Constructor initializes the required user records
     * Queries for 'Veruna Admin' and 'Unclaimed Account' users
     */
    public RI_Account_ChangeOwnerScheduler() {
        verunaAdminUser = [SELECT Id FROM User WHERE Name = 'Veruna Admin' LIMIT 1];
        unclaimedAccountUser = [SELECT Id FROM User WHERE Name = 'Unclaimed Account' LIMIT 1];
    }

    /**
     * @description Start method for the batch process
     * Identifies accounts eligible for ownership change based on policy criteria
     * 
     * @param batchableContext The batch context
     * @return Database.QueryLocator Query for accounts to process
     */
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

    /**
     * @description Retrieves IDs of accounts owned by the Unclaimed Account user
     * @return Set<Id> Set of account IDs owned by Unclaimed Account user
     */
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

    /**
     * @description Creates a map of account IDs to their associated policies
     * @param accountIds Set of account IDs to query policies for
     * @return Map<Id, List<VRNA__Policy__c>> Map of account IDs to their policies
     */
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

    /**
     * @description Determines if an account's policies make it eligible for ownership change
     * @param policies List of policies associated with the account
     * @param effectiveDateThreshold The date threshold for policy effective dates
     * @return Boolean True if account is eligible for ownership change
     */
    private Boolean isEligibleForOwnerChange(List<VRNA__Policy__c> policies, Date effectiveDateThreshold) {
        for (VRNA__Policy__c policy : policies) {
            if (policy.VRNA__Effective_Date__c >= effectiveDateThreshold || 
                (policy.OwnerId != verunaAdminUser.Id && policy.OwnerId != unclaimedAccountUser.Id)) {
                return false;
            }
        }
        return true;
    }

    /**
     * @description Execute method for the batch process
     * Updates account ownership to Veruna Admin
     * 
     * @param batchableContext The batch context
     * @param accounts List of accounts to process
     */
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

    /**
     * @description Finish method for the batch process
     * Logs completion of the batch job
     * 
     * @param batchableContext The batch context
     */
    public void finish(Database.BatchableContext batchableContext) {
        Logger.info('RI_Account_ChangeOwner Batch Completed');
        Logger.saveLog();
    }

    /**
     * @description Execute method for the schedulable interface
     * Initiates the batch process
     * 
     * @param schedulableContext The schedulable context
     */
    public void execute(SchedulableContext schedulableContext) {
        Database.executeBatch(this);
    }
}