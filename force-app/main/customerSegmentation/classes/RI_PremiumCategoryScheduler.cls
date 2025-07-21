/**
 * @description Scheduler and Batch class to update Customer Segmentation Premium Category on Account records.
 * This class processes accounts with policies and calculates premium categories based on policy types
 * and premium amounts. It also clears categories for accounts without active policies.
 *
 * @author Kishan
 * @created 2025
 */
public with sharing class RI_PremiumCategoryScheduler implements Schedulable, Database.Batchable<SObject> {
    private static final Integer DEFAULT_BATCH_SIZE = 200;
    private Integer batchSize;

    /**
     * @description Default constructor that initializes the batch size to the default value
     */
    public RI_PremiumCategoryScheduler() {
        this.batchSize = DEFAULT_BATCH_SIZE;
    }

    /**
     * @description Constructor that allows setting a custom batch size
     * @param batchSize Custom batch size for processing accounts (defaults to 200 if null or invalid)
     */
    public RI_PremiumCategoryScheduler(Integer batchSize) {
        this.batchSize = (batchSize != null && batchSize > 0) ? batchSize : DEFAULT_BATCH_SIZE;
    }

    /**
     * @description Schedulable execute method that starts the batch job
     * @param sc The schedulable context
     */
    public void execute(SchedulableContext sc) {
        Database.executeBatch(new RI_PremiumCategoryScheduler(this.batchSize), this.batchSize);
    }

    /**
     * @description Batch start method that returns a query locator for all accounts with policies
     * @param bc The batchable context
     * @return Database.QueryLocator Query locator for accounts that have at least one policy
     */
    public Database.QueryLocator start(Database.BatchableContext bc) {
        // Pull all Accounts with at least one Policy
        String query = 'SELECT Id FROM Account WHERE Id IN (' + 'SELECT VRNA__Account__c FROM VRNA__Policy__c)';
        return Database.getQueryLocator(query);
    }

    /**
     * @description Batch execute method that processes a chunk of accounts and updates their premium categories
     * @param bc The batchable context
     * @param scope List of Account records to process in this batch chunk
     */
    public void execute(Database.BatchableContext bc, List<Account> scope) {
        if (scope == null || scope.isEmpty()) {
            return;
        }

        try {
            Set<Id> allAccountIds = collectAccountIds(scope);
            Set<Id> accountsWithActivePolicies = findAccountsWithActivePolicies(allAccountIds);

            updateAccountsWithActivePolicies(accountsWithActivePolicies);
            clearAccountsWithoutActivePolicies(allAccountIds, accountsWithActivePolicies);
        } catch (Exception e) {
            Logger.error('Error in RI_PremiumCategoryScheduler batch execution: ' + e.getMessage());
            Logger.error('Stack trace: ' + e.getStackTraceString());
            Logger.saveLog();
        }
    }

    /**
     * @description Collects Account IDs from the batch scope
     * @param scope List of Account records to process
     * @return Set of Account IDs
     */
    private Set<Id> collectAccountIds(List<Account> scope) {
        Set<Id> accountIds = new Set<Id>();
        for (Account acc : scope) {
            accountIds.add(acc.Id);
        }
        return accountIds;
    }

    /**
     * @description Finds accounts that have active policies using aggregate query
     * @param allAccountIds Set of Account IDs to check
     * @return Set of Account IDs that have active policies
     */
    private Set<Id> findAccountsWithActivePolicies(Set<Id> allAccountIds) {
        Set<Id> accountsWithActivePolicies = new Set<Id>();
        for (AggregateResult ar : [
            SELECT VRNA__Account__c
            FROM VRNA__Policy__c
            WHERE
                VRNA__Account__c IN :allAccountIds
                AND Active_Policy__c = TRUE
                AND VRNA__Initial_Premium_Amount__c != NULL
                AND VRNA__Initial_Premium_Amount__c > 0
            GROUP BY VRNA__Account__c
        ]) {
            accountsWithActivePolicies.add((Id) ar.get('VRNA__Account__c'));
        }
        return accountsWithActivePolicies;
    }

    /**
     * @description Updates premium categories for accounts with active policies
     * @param accountsToUpdate Set of Account IDs that have active policies
     */
    private void updateAccountsWithActivePolicies(Set<Id> accountsToUpdate) {
        if (!accountsToUpdate.isEmpty()) {
            RI_PremiumCategoryHandler.updatePremiumCategory(accountsToUpdate);
        }
    }

    /**
     * @description Clears premium categories for accounts without active policies
     * @param allAccountIds All Account IDs in the batch
     * @param accountsWithActivePolicies Account IDs that have active policies
     */
    private void clearAccountsWithoutActivePolicies(Set<Id> allAccountIds, Set<Id> accountsWithActivePolicies) {
        Set<Id> accountsToClear = allAccountIds.clone();
        accountsToClear.removeAll(accountsWithActivePolicies);

        if (!accountsToClear.isEmpty()) {
            List<Account> accountsToNullify = buildAccountsToNullify(accountsToClear);
            Database.update(accountsToNullify, false);
        }
    }

    /**
     * @description Builds list of Account records with null premium categories
     * @param accountIds Set of Account IDs to nullify
     * @return List of Account records ready for update
     */
    private List<Account> buildAccountsToNullify(Set<Id> accountIds) {
        List<Account> accountsToNullify = new List<Account>();
        for (Id accId : accountIds) {
            accountsToNullify.add(new Account(Id = accId, Customer_Segmentation_Premium_Category__c = null));
        }
        return accountsToNullify;
    }

    /**
     * @description Batch finish method that logs the completion status and results
     * @param bc The batchable context containing job execution details
     */
    public void finish(Database.BatchableContext bc) {
        AsyncApexJob job = [
            SELECT Id, Status, NumberOfErrors, JobItemsProcessed, TotalJobItems, CreatedDate, CompletedDate
            FROM AsyncApexJob
            WHERE Id = :bc.getJobId()
        ];
        String logMessage = String.format(
            'RI_PremiumCategoryScheduler batch completed. Status: {0}, Processed: {1}/{2}, Errors: {3}',
            new List<String>{
                job.Status,
                String.valueOf(job.JobItemsProcessed),
                String.valueOf(job.TotalJobItems),
                String.valueOf(job.NumberOfErrors)
            }
        );
        if (job.NumberOfErrors > 0) {
            Logger.error(logMessage);
        } else {
            Logger.info(logMessage);
        }
        Logger.saveLog();
    }
}
