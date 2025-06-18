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
        // Fail fast if no records or no permissions
        if (newList == null || newList.isEmpty()) {
            return;
        }

        // Validate permissions upfront
        validateUpdatePermissions();

        List<Account> accountsToUpdate = getAccountsWithUpdatedTiers(newList);
        if (!accountsToUpdate.isEmpty()) {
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

                // Direct comparison instead of separate method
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
     * @description Custom exception class for Account Customer Tier processing
     */
    public class RI_AccountCustomerTierException extends Exception {
    }
}
