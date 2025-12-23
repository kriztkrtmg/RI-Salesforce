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
    public static void updatePremiumCategory(Set<Id> accountIds) {
        if (accountIds == null || accountIds.isEmpty()) {
            return;
        }

        try {
            // Get active policies for the accounts
            List<VRNA__Policy__c> activePolicies = getActivePolicies(accountIds);

            // Group policies by account
            Map<Id, List<VRNA__Policy__c>> accountPoliciesMap = groupPoliciesByAccount(activePolicies);

            // Calculate premium category for each account using the calculator
            Map<Id, String> accountCategoryMap = RI_PremiumCategoryCalculator.calculatePremiumCategories(
                accountPoliciesMap
            );

            // Update accounts with their calculated categories
            updateAccounts(accountCategoryMap);
        } catch (Exception e) {
            Logger.error('Error updating Customer Segmentation Premium Category: ' + e.getMessage());
            Logger.saveLog();
        }
    }

    /**
     * @description Retrieves active policies for the given account IDs. The scheduler has already
     * filtered to only pass account IDs that have active policies with valid premium amounts.
     *
     * @param accountIds Set of Account IDs to retrieve policies for (pre-filtered by scheduler)
     * @return List of active policies for the given accounts
     */
    private static List<VRNA__Policy__c> getActivePolicies(Set<Id> accountIds) {
        return [
            SELECT Id, VRNA__Account__c, VRNA__Policy_Type__c, VRNA__Initial_Premium_Amount__c, VRNA__Department__c
            FROM VRNA__Policy__c
            WHERE
                VRNA__Account__c IN :accountIds
                AND Active_Policy__c = TRUE
                AND VRNA__Initial_Premium_Amount__c != NULL
                AND VRNA__Initial_Premium_Amount__c > 0
            WITH SECURITY_ENFORCED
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
     * @description Updates accounts with their calculated premium categories.
     *
     * @param accountCategoryMap Map of Account ID to calculated premium category
     */
    private static void updateAccounts(Map<Id, String> accountCategoryMap) {
        if (accountCategoryMap.isEmpty()) {
            return;
        }

        List<Account> accountsToUpdate = new List<Account>();
        for (Id accountId : accountCategoryMap.keySet()) {
            accountsToUpdate.add(
                new Account(
                    Id = accountId,
                    Customer_Segmentation_Premium_Category__c = accountCategoryMap.get(accountId)
                )
            );
        }

        if (!accountsToUpdate.isEmpty()) {
            List<Database.SaveResult> results = Database.update(accountsToUpdate, false);
            logUpdateResults(results);
        }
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
