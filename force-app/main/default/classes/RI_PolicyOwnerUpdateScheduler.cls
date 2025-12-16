/**
 * @description Scheduler and Batch class to update Policy ownership from inactive owners to active Primary Producer or Account Manager.
 * This class processes policies where the owner is inactive:
 * - House policies: AM (if active)
 * - Non-house policies: Primary Producer (if active) → AM (if active)
 *
 * @author Rashu Shrestha
 * @created 2025
 */
public with sharing class RI_PolicyOwnerUpdateScheduler implements Schedulable, Database.Batchable<SObject> {
    /**
     * @description Builds the query for policies
     * @return String Query for policies
     */
    private static final String POLICY_QUERY_FIELDS =
        'Id, OwnerId, VRNA__House__c, VRNA__Account_Manager__c, VRNA__Primary_Producer__c,' +
        'Owner.IsActive, VRNA__Account_Manager__r.IsActive, VRNA__Primary_Producer__r.IsActive, Active_Policy__c';

    /**
     * @description Object name for policies
     */
    private static final String POLICY_OBJECT = 'VRNA__Policy__c';

    /**
     * @description Where clause for policies
     */
    private static final String POLICY_QUERY_WHERE = 'Owner.IsActive = false AND Active_Policy__c = true AND CCV_Policy__c = false';

    /**
     * @description Helper class to log scheduler results
     */
    private RI_SchedulerLogHelper schedulerLogHelper = new RI_SchedulerLogHelper();

    /**
     * @description Batch start method that returns a query locator for policies needing owner update
     * @param bc The batchable context
     * @return Database.QueryLocator Query locator for all policies with inactive owners and active policy status
     */
    public Database.QueryLocator start(Database.BatchableContext bc) {
        String query = buildPolicyQuery();
        return Database.getQueryLocator(query);
    }

    /**
     * @description Batch execute method that processes a chunk of policies and updates their owners
     * @param bc The batchable context
     * @param scope List of Policy records to process in this batch chunk
     */
    public void execute(Database.BatchableContext bc, List<VRNA__Policy__c> scope) {
        if (scope == null || scope.isEmpty()) {
            return;
        }

        Map<Id, VRNA__Policy__c> policiesToUpdate = new Map<Id, VRNA__Policy__c>();
        policiesToUpdate = processPoliciesForUpdate(scope, policiesToUpdate);

        if (!policiesToUpdate.isEmpty()) {
            updatePolicyOwners(policiesToUpdate.values());
        }
    }

    /**
     * @description Processes policies for update
     * @param scope List of Policy records to process
     * @param policiesToUpdate Map of policies to update
     * @return Map of policies to update
     */
    private Map<Id, VRNA__Policy__c> processPoliciesForUpdate(
        List<VRNA__Policy__c> scope,
        Map<Id, VRNA__Policy__c> policiesToUpdate
    ) {
        if (scope == null || scope.isEmpty()) {
            return policiesToUpdate;
        }

        for (VRNA__Policy__c policy : scope) {
            if (policy.VRNA__House__c == true) {
                accountManagerAsOwner(policy, policiesToUpdate);
            } else {
                primaryProducerAsOwner(policy, policiesToUpdate);
            }
        }
        return policiesToUpdate;
    }

    /**
     * @description Updates policy owner to Account Manager if active
     * @param policy The policy to update
     * @param policiesToUpdate Map of policies to update
     */
    private void accountManagerAsOwner(VRNA__Policy__c policy, Map<Id, VRNA__Policy__c> policiesToUpdate) {
        if (policy.VRNA__Account_Manager__r.IsActive == true) {
            policy.OwnerId = policy.VRNA__Account_Manager__c;
            policiesToUpdate.put(policy.Id, policy);
        }
    }

    /**
     * @description Updates policy owner to Primary Producer if active
     * @param policy The policy to update
     * @param policiesToUpdate Map of policies to update
     */
    private void primaryProducerAsOwner(VRNA__Policy__c policy, Map<Id, VRNA__Policy__c> policiesToUpdate) {
        if (policy.VRNA__Primary_Producer__r.IsActive == true) {
            policy.OwnerId = policy.VRNA__Primary_Producer__c;
            policiesToUpdate.put(policy.Id, policy);
        } else {
            accountManagerAsOwner(policy, policiesToUpdate);
        }
    }

    /**
     * @description Schedulable execute method that starts the batch job
     * @param sc The schedulable context
     */
    public void execute(SchedulableContext sc) {
        Database.executeBatch(this, 20);
    }

    /**
     * @description Updates policy owners
     * @param policies List of policies to update
     */
    private void updatePolicyOwners(List<VRNA__Policy__c> policies) {
        List<Database.SaveResult> updateResults = Database.update(policies, false);
        schedulerLogHelper.logSaveResults(updateResults, 'update');
    }

    /**
     * @description Batch finish method that logs the completion status and results
     * @param bc The batchable context containing job execution details
     */
    public void finish(Database.BatchableContext bc) {
        Logger.info('PolicyOwnerUpdateScheduler Batch Completed');
        Logger.saveLog();
    }

    /**
     * @description Builds the query for policies
     * @return String Query for policies
     */
    private static String buildPolicyQuery() {
        String query = 'SELECT ' + POLICY_QUERY_FIELDS + ' FROM ' + POLICY_OBJECT + ' WHERE ' + POLICY_QUERY_WHERE;
        return query;
    }
}
