/**
 * @description       : Handler class for account metrics
 * @author            : Sumee
 * @group             : Customer Segmentation
 * @last modified on  : 06-30-2025
 * @last modified by  : Sumee
 **/
public with sharing class RI_AccountMetricsHandler {
    // Updated to use Active_Policy__c flag instead of status-based filtering
    // The Active_Policy__c flag is managed by RI_PolicyActiveFlaggingHelper class

    /**
     * @description Updates customer segmentation policy density and cross-sell potential when a policy is deleted.
     * @param deletedPolicies List of deleted policy records
     */
    public static void updateCustomerSegmentationAfterDelete(List<VRNA__Policy__c> deletedPolicies) {
        Set<Id> accountIdsToUpdate = extractAccountIds(deletedPolicies);
        executeCustomerSegmentationBatch(accountIdsToUpdate);
    }

    /**
     * @description Updates customer segmentation policy density and cross-sell potential when policy active status changes
     * @param current List of current policy records
     * @param historyMap Map of old policy records (optional, for update scenarios)
     */
    public static void updateCustomerSegmentationOnActiveStatusChange(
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
     * @description Updates customer segmentation when CCV status changes
     * @param current List of current policy records
     * @param historyMap Map of old policy records (optional, for update scenarios)
     */
    public static void updateCustomerSegmentationOnCCVChange(
        List<VRNA__Policy__c> current,
        Map<Id, VRNA__Policy__c> historyMap
    ) {
        Set<Id> accountIdsToUpdate = new Set<Id>();

        for (VRNA__Policy__c policy : current) {
            if (shouldUpdateAccountForCCVChange(policy, historyMap)) {
                accountIdsToUpdate.add(policy.VRNA__Account__c);
            }
        }

        executeCustomerSegmentationBatch(accountIdsToUpdate);
    }

    /**
     * @description Helper method to check if a policy is active
     * @param policy The policy record
     * @return True if the policy is active
     */
    private static Boolean isActivePolicy(VRNA__Policy__c policy) {
        return policy.Active_Policy__c == true;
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
     * @description Determines if an account should be updated based on policy active status changes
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
            return isActivePolicy(policy);
        }

        // For updated records
        VRNA__Policy__c oldPolicy = historyMap.get(policy.Id);
        if (oldPolicy == null) {
            return isActivePolicy(policy);
        }

        // Update if the active status changed (both becoming active and becoming inactive)
        return oldPolicy.Active_Policy__c != policy.Active_Policy__c;
    }

    /**
     * @description Determines if an account should be updated based on CCV status changes
     * @param policy Current policy record
     * @param historyMap Map of old policy records
     * @return True if account should be updated
     */
    private static Boolean shouldUpdateAccountForCCVChange(
        VRNA__Policy__c policy,
        Map<Id, VRNA__Policy__c> historyMap
    ) {
        if (policy.VRNA__Account__c == null) {
            return false;
        }

        // For new records (no history)
        if (historyMap == null) {
            return policy.CCV_Policy__c == true;
        }

        // For updated records
        VRNA__Policy__c oldPolicy = historyMap.get(policy.Id);
        if (oldPolicy == null) {
            return policy.CCV_Policy__c == true;
        }

        // Update if the CCV status changed
        return oldPolicy.CCV_Policy__c != policy.CCV_Policy__c;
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
