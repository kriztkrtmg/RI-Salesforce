/**
 * @description Batch and Schedulable class for remarketing policies that are approaching expiration.
 * This class handles the cloning of policies for remarketing purposes based on specific criteria
 * such as days until expiration and department type.
 * @author Ranjan
 * @LastModifiedBy: Ranjan
 * @date 2025-06-02
 */
public class RI_RenewPolicyScheduler implements Database.Batchable<sObject>, Schedulable {
    private RI_RenewPolicyQueryBuilder queryBuilder;
    private RI_RenewPolicyCloningService cloningService;

    /**
     * @description Constructor for RI_RenewPolicyScheduler
     */
    public RI_RenewPolicyScheduler() {
        this.queryBuilder = new RI_RenewPolicyQueryBuilder();
        this.cloningService = new RI_RenewPolicyCloningService();
    }

    /**
     * @description Starts the batch process by querying eligible policies for remarketing
     * @param batchableContext The batch context
     * @return Database.QueryLocator containing the query for eligible policies
     * @throws AuraHandledException if user doesn't have access to the Policy object
     */
    public Database.QueryLocator start(Database.BatchableContext batchableContext) {
        String query = queryBuilder.buildEligiblePoliciesQuery();
        return Database.getQueryLocator(query);
    }

    /**
     * @description Executes the batch process for the given policies
     * @param batchableContext The batch context
     * @param policies List of policies to process
     */
    public void execute(Database.BatchableContext batchableContext, List<VRNA__Policy__c> policies) {
        Logger.info('number of policies: ' + policies.size());
        cloningService.processEligiblePolicies(policies);
    }

    /**
     * @description Called when the batch job is finished
     * @param batchableContext The batch context
     */
    public void finish(Database.BatchableContext batchableContext) {
        Logger.info('PolicyRenewScheduler Completed');
        Logger.saveLog();
    }

    /**
     * @description Executes the schedulable job by starting the batch process
     * @param schedulableContext The schedulable context
     */
    public void execute(SchedulableContext schedulableContext) {
        Database.executeBatch(this, 20);
    }
}
