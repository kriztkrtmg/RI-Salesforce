/**
 * @description       : Handler class for Account Customer Tier trigger
 * @author            : Sumee
 * @group             :
 * @last modified on  : 06-18-2025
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
     */
    public static void processRecords(List<Account> newList) {
        if (newList == null || newList.isEmpty()) {
            return;
        }

        if (!hasUpdatePermission()) {
            return;
        }

        updateCustomerTiers(newList);
    }

    /**
     * @description Updates customer tiers for the provided accounts
     * @param accounts List of accounts to update
     */
    private static void updateCustomerTiers(List<Account> accounts) {
        List<Account> accountsToUpdate = getAccountsWithUpdatedTiers(accounts);

        if (!accountsToUpdate.isEmpty()) {
            updateAccountRecords(accountsToUpdate);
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
            Account updatedAccount = processAccountTier(acc);
            if (updatedAccount != null) {
                accountsToUpdate.add(updatedAccount);
            }
        }
        return accountsToUpdate;
    }

    /**
     * @description Processes a single account's tier and returns an updated account if needed
     * @param acc The account to process
     * @return Account Updated account record or null if no update needed
     */
    private static Account processAccountTier(Account acc) {
        try {
            RI_CustomerTierCalculator.TierCriteria criteria = buildCriteriaFromAccount(acc);
            String newTier = RI_CustomerTierCalculator.calculateTier(criteria);
            return acc.get(TIER_FIELD) != newTier ? buildAccountForUpdate(acc.Id, newTier) : null;
        } catch (Exception e) {
            return null;
        }
    }

    /**
     * @description Updates account records with new tier values
     * @param accountsToUpdate List of accounts to update
     */
    private static void updateAccountRecords(List<Account> accountsToUpdate) {
        validateUpdatePermissions();
        try {
            update accountsToUpdate;
        } catch (DmlException e) {
            throw new RI_AccountCustomerTierException('Failed to update account tiers: ' + e.getMessage());
        }
    }

    /**
     * @description Validates CRUD permissions for account updates
     * @throws RI_AccountCustomerTierException if insufficient permissions
     */
    private static void validateUpdatePermissions() {
        if (
            !Schema.sObjectType.Account.isUpdateable() ||
            !Schema.sObjectType.Account.fields.getMap().get(TIER_FIELD).getDescribe().isUpdateable()
        ) {
            throw new RI_AccountCustomerTierException('Insufficient permissions to update Account records');
        }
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
     * @description Builds an account record for update with the new tier
     * @param accId The account ID
     * @param newTier The new tier value
     * @return Account The account record for update
     */
    private static Account buildAccountForUpdate(Id accId, String newTier) {
        return new Account(Id = accId, Customer_Tier__c = newTier);
    }

    /**
     * @description Checks if the current user has permission to update Account records
     * @return Boolean True if the user has update permission
     */
    private static Boolean hasUpdatePermission() {
        return Schema.sObjectType.Account.isUpdateable() &&
            Schema.sObjectType.Account.fields.getMap().get(TIER_FIELD).getDescribe().isUpdateable();
    }

    /**
     * @description Custom exception class for Account Customer Tier processing
     */
    public class RI_AccountCustomerTierException extends Exception {
    }
}
