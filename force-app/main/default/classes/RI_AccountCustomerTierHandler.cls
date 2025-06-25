/**
 * @description       : Handler class for Account Customer Tier trigger
 * @author            : Sumee
 * @group             :
 * @last modified on  : 06-19-2025
 * @last modified by  : Sumee
 **/
public with sharing class RI_AccountCustomerTierHandler {
    private static final String PREMIUM_FIELD = 'Customer_Segmentation_Premium_Category__c';
    private static final String POLICY_DENSITY_FIELD = 'Customer_Segmentation_PolicyDensity_Cate__c';
    private static final String CROSS_SELL_FIELD = 'Customer_Segmentation_CrossSell_Category__c';
    private static final String TIER_FIELD = 'Customer_Tier__c';

    /**
     * @description Main method to process records and update customer tiers
     * @param newList List of new Account records
     * @param oldList List of old Account records
     */
    public static void processRecords(List<Account> newList, List<Account> oldList) {
        // Fail fast if no records or no permissions
        if (newList == null || newList.isEmpty() || !validateUpdatePermissions()) {
            return;
        }
        List<Account> accountsWithChangedFields = getAccountsWithChangedFields(newList, oldList);
        if (accountsWithChangedFields.isEmpty()) {
            return;
        }

        List<Account> accountsToUpdate = getAccountsWithUpdatedTiers(accountsWithChangedFields);
        if (!accountsToUpdate.isEmpty() && Schema.sObjectType.Account.isUpdateable()) {
            try {
                update accountsToUpdate;
            } catch (DmlException e) {
                throw new RI_AccountCustomerTierException('Failed to update account tiers: ' + e.getMessage());
            }
        }
    }

    /**
     * @description Processes accounts and returns a list of accounts that need tier updates
     * @param accounts List of accounts to process
     * @return List<Account> List of accounts that need tier updates
     */
    private static List<Account> getAccountsWithUpdatedTiers(List<Account> accounts) {
        List<Account> accountsToUpdate = new List<Account>();

        for (Account acc : accounts) {
            try {
                RI_CustomerTierCalculator.TierCriteria criteria = buildCriteriaFromAccount(acc);
                String newTier = RI_CustomerTierCalculator.calculateTier(criteria);

                if (acc.get(TIER_FIELD) != newTier) {
                    accountsToUpdate.add(new Account(Id = acc.Id, Customer_Tier__c = newTier));
                }
            } catch (Exception e) {
                // Skip this account if there's an error in processing
                continue;
            }
        }
        return accountsToUpdate;
    }

    /**
     * @description Builds tier criteria from account fields
     * @param acc The account to build criteria from
     * @return RI_CustomerTierCalculator.TierCriteria The built criteria
     */
    private static RI_CustomerTierCalculator.TierCriteria buildCriteriaFromAccount(Account acc) {
        String premium = normalize(acc.get(PREMIUM_FIELD));
        String policyDensity = normalize(acc.get(POLICY_DENSITY_FIELD));
        String crossSell = normalize(acc.get(CROSS_SELL_FIELD));
        return new RI_CustomerTierCalculator.TierCriteria(premium, policyDensity, crossSell);
    }

    /**
     * @description Normalizes field values to lowercase and handles null values
     * @param value The value to normalize
     * @return String The normalized value
     */
    private static String normalize(Object value) {
        return value != null ? String.valueOf(value).toLowerCase().trim() : null;
    }

    /**
     * @description Validates CRUD permissions for account updates
     * @return Boolean True if permissions are valid, false otherwise
     */
    private static boolean validateUpdatePermissions() {
        if (
            !Schema.sObjectType.Account.isUpdateable() ||
            !Schema.sObjectType.Account.fields.getMap().get(TIER_FIELD).getDescribe().isUpdateable()
        ) {
            return false;
        }
        return true;
    }

    /**
     * @description Gets accounts with changed fields
     * @param newList List of new Account records
     * @param oldList List of old Account records
     * @return List<Account> List of accounts with changed fields
     */
    private static List<Account> getAccountsWithChangedFields(List<Account> newList, List<Account> oldList) {
        if (oldList == null || oldList.isEmpty()) {
            return newList;
        }
        List<Account> accountsWithChangedFields = new List<Account>();
        for (Account acc : newList) {
            Account oldAcc = oldList.get(newList.indexOf(acc));
            if (
                acc.get(PREMIUM_FIELD) != oldAcc.get(PREMIUM_FIELD) ||
                acc.get(POLICY_DENSITY_FIELD) != oldAcc.get(POLICY_DENSITY_FIELD) ||
                acc.get(CROSS_SELL_FIELD) != oldAcc.get(CROSS_SELL_FIELD)
            ) {
                accountsWithChangedFields.add(acc);
            }
        }
        return accountsWithChangedFields;
    }

    /**
     * @description Custom exception class for Account Customer Tier processing
     */
    public class RI_AccountCustomerTierException extends Exception {
    }
}
