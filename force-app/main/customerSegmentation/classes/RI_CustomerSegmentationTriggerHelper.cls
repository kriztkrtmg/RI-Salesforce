/**
 * @class RI_CustomerSegmentationTriggerHelper
 * @description Helper class to handle customer segmentation trigger logic.
 *              Extracts segmentation-specific logic from the main Account trigger handler
 *              to reduce complexity and improve maintainability.
 *
 * @author Sumee
 * @created 2025-06-30
 */
public with sharing class RI_CustomerSegmentationTriggerHelper {
    /**
     * @description Triggers customer segmentation calculation for new accounts
     * @param accountIds Set of Account IDs to process
     */
    public static void triggerSegmentationForNewAccounts(Set<Id> accountIds) {
        if (shouldTriggerSegmentation(accountIds)) {
            Database.executeBatch(new RI_CustomerSegmentationScheduler(true, new List<Id>(accountIds)), 200);
        }
    }

    /**
     * @description Triggers customer segmentation calculation for updated accounts
     * @param currentAccounts List of current Account records
     * @param oldAccounts List of old Account records
     */
    public static void triggerSegmentationForUpdatedAccounts(Account[] currentAccounts, Account[] oldAccounts) {
        Set<Id> accountIdsForSegmentation = getAccountsWithSegmentationChanges(currentAccounts, oldAccounts);

        if (shouldTriggerSegmentation(accountIdsForSegmentation)) {
            Database.executeBatch(
                new RI_CustomerSegmentationScheduler(true, new List<Id>(accountIdsForSegmentation)),
                200
            );
        }
    }

    /**
     * @description Determines if segmentation should be triggered based on account IDs
     * @param accountIds Set of Account IDs to check
     * @return Boolean True if segmentation should be triggered
     */
    private static Boolean shouldTriggerSegmentation(Set<Id> accountIds) {
        return !accountIds.isEmpty() && !Test.isRunningTest();
    }

    /**
     * @description Identifies accounts with segmentation-relevant field changes
     * @param currentAccounts List of current Account records
     * @param oldAccounts List of old Account records
     * @return Set<Id> Set of Account IDs with segmentation changes
     */
    private static Set<Id> getAccountsWithSegmentationChanges(Account[] currentAccounts, Account[] oldAccounts) {
        Set<Id> accountIdsForSegmentation = new Set<Id>();
        Map<Id, Account> oldAccountMap = new Map<Id, Account>(oldAccounts);

        for (Account account : currentAccounts) {
            Account oldAccount = oldAccountMap.get(account.Id);
            if (hasSegmentationFieldsChanged(account, oldAccount)) {
                accountIdsForSegmentation.add(account.Id);
            }
        }

        return accountIdsForSegmentation;
    }

    /**
     * @description Checks if segmentation-relevant fields have changed
     * @param account Current account record
     * @param oldAccount Previous account record
     * @return Boolean True if segmentation fields changed
     */
    private static Boolean hasSegmentationFieldsChanged(Account account, Account oldAccount) {
        return account.VRNA__Total_In_Force_CL_Policies__c != oldAccount.VRNA__Total_In_Force_CL_Policies__c ||
            account.VRNA__Total_In_Force_PL_Policies__c != oldAccount.VRNA__Total_In_Force_PL_Policies__c ||
            account.VRNA__Total_In_Force_LOBs__c != oldAccount.VRNA__Total_In_Force_LOBs__c ||
            account.RecordTypeId != oldAccount.RecordTypeId;
    }
}
