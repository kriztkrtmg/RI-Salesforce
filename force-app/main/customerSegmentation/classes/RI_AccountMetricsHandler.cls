/**
 * @description       : Handler class for account metrics
 * @author            : Sumee
 * @group             : Customer Segmentation
 * @last modified on  : 06-30-2025
 * @last modified by  : Sumee
 **/
public with sharing class RI_AccountMetricsHandler {
    // Constants for policy statuses
    private static final Set<String> WRITTEN_SOLD_STATUSES = new Set<String>{ 'New', 'Renewal', 'Written (Sold)' };

    /**
     * @description Updates customer segmentation policy density and cross-sell potential when a policy is deleted.
     * @param deletedPolicies List of deleted policy records
     */
    public static void updateCustomerSegmentationAfterDelete(List<VRNA__Policy__c> deletedPolicies) {
        Set<Id> accountIdsToUpdate = extractAccountIds(deletedPolicies);
        executeCustomerSegmentationBatch(accountIdsToUpdate);
    }

    /**
     * @description Updates customer segmentation policy density and cross-sell potential when policy is written sold
     * @param current List of current policy records
     * @param historyMap Map of old policy records (optional, for update scenarios)
     */
    public static void updateCustomerSegmentationOnWrittenSold(
        List<VRNA__Policy__c> current,
        Map<Id, VRNA__Policy__c> historyMap
    ) {
        Set<Id> accountIdsToUpdate = new Set<Id>();

        for (VRNA__Policy__c policy : current) {
            if (shouldUpdateAccountForPolicy(policy, historyMap)) {
                accountIdsToUpdate.add(policy.VRNA__Account__c);
            }
        }

        executeCustomerSegmentationBatch(accountIdsToUpdate);
    }

    /**
     * @description Helper method to check if a policy is in written sold status
     * @param policy The policy record
     * @return True if the policy is written sold
     */
    private static Boolean isWrittenSoldPolicy(VRNA__Policy__c policy) {
        return WRITTEN_SOLD_STATUSES.contains(policy.VRNA__Status__c);
    }

    /**
     * @description Extracts account IDs from a list of policies
     * @param policies List of policy records
     * @return Set of account IDs
     */
    private static Set<Id> extractAccountIds(List<VRNA__Policy__c> policies) {
        Set<Id> accountIds = new Set<Id>();

        for (VRNA__Policy__c policy : policies) {
            if (policy.VRNA__Account__c != null) {
                accountIds.add(policy.VRNA__Account__c);
            }
        }

        return accountIds;
    }

    /**
     * @description Determines if an account should be updated based on policy changes
     * @param policy Current policy record
     * @param historyMap Map of old policy records
     * @return True if account should be updated
     */
    private static Boolean shouldUpdateAccountForPolicy(VRNA__Policy__c policy, Map<Id, VRNA__Policy__c> historyMap) {
        if (policy.VRNA__Account__c == null) {
            return false;
        }

        // For new records (no history)
        if (historyMap == null) {
            return isWrittenSoldPolicy(policy);
        }

        // For updated records
        VRNA__Policy__c oldPolicy = historyMap.get(policy.Id);
        if (oldPolicy == null) {
            return isWrittenSoldPolicy(policy);
        }

        return !isWrittenSoldPolicy(oldPolicy) && isWrittenSoldPolicy(policy);
    }

    /**
     * @description Executes the customer segmentation batch job
     * @param accountIds Set of account IDs to process
     */
    private static void executeCustomerSegmentationBatch(Set<Id> accountIds) {
        if (accountIds.isEmpty()) {
            return;
        }

        List<Id> accountIdsList = new List<Id>(accountIds);
        RI_CustomerSegmentationScheduler batch = new RI_CustomerSegmentationScheduler(true, accountIdsList);
        Database.executeBatch(batch, 200);
    }
}
