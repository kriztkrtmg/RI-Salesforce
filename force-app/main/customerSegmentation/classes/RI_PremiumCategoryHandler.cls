/**
 * @description Handler class for updating Customer Segmentation Premium Category on Account
 * based on policy premium amounts and policy types.
 *
 * This class orchestrates the process of retrieving policies, calculating categories using
 * the RI_PremiumCategoryCalculator, and updating accounts with their calculated categories.
 *
 * @author Sumee
 * @created 2025
 */
public with sharing class RI_PremiumCategoryHandler {
    /**
     * @description Main entry point method that updates the Customer Segmentation Premium Category for accounts
     * based on their active policies. This method orchestrates the entire process from retrieving policies
     * to calculating categories and updating accounts.
     *
     * @param accountIds Set of Account IDs to update with their calculated premium categories
     */
    public static void updateCustomerSegmentationPremiumCategory(Set<Id> accountIds) {
        if (accountIds == null || accountIds.isEmpty()) {
            return;
        }

        try {
            // Get active policies for the accounts
            List<VRNA__Policy__c> activePolicies = getActivePolicies(accountIds);

            if (activePolicies.isEmpty()) {
                // If no active policies, set category to null
                updateAccountsWithCategory(accountIds, null);
                return;
            }

            // Group policies by account
            Map<Id, List<VRNA__Policy__c>> accountPoliciesMap = groupPoliciesByAccount(activePolicies);

            // Calculate premium category for each account using the calculator
            Map<Id, String> accountCategoryMap = RI_PremiumCategoryCalculator.calculatePremiumCategories(
                accountPoliciesMap
            );

            // Update accounts with their calculated categories
            updateAccountsWithCategory(accountCategoryMap.keySet(), accountCategoryMap);
        } catch (Exception e) {
            Logger.error('Error updating Customer Segmentation Premium Category: ' + e.getMessage());
            Logger.saveLog();
        }
    }

    /**
     * @description Retrieves active policies for the given account IDs. Only policies with status 'New' or 'Renewal',
     * non-CCV policies, and with valid premium amounts are considered active.
     *
     * @param accountIds Set of Account IDs to retrieve policies for
     * @return List of active policies that meet the criteria for categorization
     */
    private static List<VRNA__Policy__c> getActivePolicies(Set<Id> accountIds) {
        return [
            SELECT Id, VRNA__Account__c, VRNA__Policy_Type__c, VRNA__Initial_Premium_Amount__c
            FROM VRNA__Policy__c
            WHERE
                VRNA__Account__c IN :accountIds
                AND VRNA__Status__c IN ('New', 'Renewal')
                AND CCV_Policy__c = FALSE
                AND VRNA__Initial_Premium_Amount__c != NULL
                AND VRNA__Initial_Premium_Amount__c > 0
            WITH USER_MODE
        ];
    }

    /**
     * @description Groups policies by their associated account ID for easier processing.
     * Creates a map where each account ID maps to a list of its associated policies.
     *
     * @param policies List of policies to group by account
     * @return Map of Account ID to list of policies for that account
     */
    private static Map<Id, List<VRNA__Policy__c>> groupPoliciesByAccount(List<VRNA__Policy__c> policies) {
        Map<Id, List<VRNA__Policy__c>> accountPoliciesMap = new Map<Id, List<VRNA__Policy__c>>();

        for (VRNA__Policy__c policy : policies) {
            if (!accountPoliciesMap.containsKey(policy.VRNA__Account__c)) {
                accountPoliciesMap.put(policy.VRNA__Account__c, new List<VRNA__Policy__c>());
            }
            accountPoliciesMap.get(policy.VRNA__Account__c).add(policy);
        }

        return accountPoliciesMap;
    }

    /**
     * @description Updates accounts with their calculated premium categories. This method handles
     * both single category updates (when all accounts get the same category) and multiple category
     * updates (when each account gets its own calculated category).
     *
     * @param accountIds Set of Account IDs to update
     * @param categoryValue Either a Map<Id, String> for different categories per account, or a String for the same category for all accounts
     */
    private static void updateAccountsWithCategory(Set<Id> accountIds, Object categoryValue) {
        List<Account> accountsToUpdate = buildAccountUpdateList(accountIds, categoryValue);

        if (!accountsToUpdate.isEmpty()) {
            List<Database.SaveResult> results = Database.update(accountsToUpdate, false);
            logUpdateResults(results);
        }
    }

    /**
     * @description Builds the list of Account records to update based on category value type.
     *
     * @param accountIds Set of Account IDs to update
     * @param categoryValue Either a Map<Id, String> for different categories per account, or a String for the same category for all accounts
     * @return List of Account records ready for update
     */
    private static List<Account> buildAccountUpdateList(Set<Id> accountIds, Object categoryValue) {
        if (categoryValue instanceof Map<Id, String>) {
            return buildAccountsWithCategoryMap((Map<Id, String>) categoryValue);
        } else {
            return buildAccountsWithSingleCategory(accountIds, (String) categoryValue);
        }
    }

    /**
     * @description Builds Account records with different categories for each account.
     *
     * @param categoryMap Map of Account ID to category value
     * @return List of Account records with individual categories
     */
    private static List<Account> buildAccountsWithCategoryMap(Map<Id, String> categoryMap) {
        List<Account> accountsToUpdate = new List<Account>();

        for (Id accountId : categoryMap.keySet()) {
            accountsToUpdate.add(
                new Account(Id = accountId, Customer_Segmentation_Premium_Category__c = categoryMap.get(accountId))
            );
        }

        return accountsToUpdate;
    }

    /**
     * @description Builds Account records with the same category for all accounts.
     *
     * @param accountIds Set of Account IDs to update
     * @param category Category value to apply to all accounts
     * @return List of Account records with the same category
     */
    private static List<Account> buildAccountsWithSingleCategory(Set<Id> accountIds, String category) {
        List<Account> accountsToUpdate = new List<Account>();

        for (Id accountId : accountIds) {
            accountsToUpdate.add(new Account(Id = accountId, Customer_Segmentation_Premium_Category__c = category));
        }

        return accountsToUpdate;
    }

    /**
     * @description Logs the results of account updates, specifically any errors that occur
     * during the update process. This method helps with debugging and monitoring the
     * success rate of category updates.
     *
     * @param results List of Database.SaveResult objects from the account update operation
     */
    private static void logUpdateResults(List<Database.SaveResult> results) {
        for (Database.SaveResult result : results) {
            if (!result.isSuccess()) {
                for (Database.Error error : result.getErrors()) {
                    Logger.error('Error updating Customer Segmentation Premium Category: ' + error.getMessage());
                }
            }
        }
    }
}
