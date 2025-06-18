/**
 * @description       : Handler class for Account Customer Tier trigger
 * @author            : Sumee
 * @group             :
 * @last modified on  : 06-17-2025
 * @last modified by  : Sumee
 **/
public with sharing class RI_AccountCustomerTierHandler {
    private static final String PREMIUM_FIELD = 'Customer_Segmentation_Premium_Category__c';
    private static final String POLICY_DENSITY_FIELD = 'Customer_Segmentation_PolicyDensity_Cate__c';
    private static final String CROSS_SELL_FIELD = 'Customer_Segmentation_CrossSell_Category__c';
    private static final String TIER_FIELD = 'Customer_Tier__c';

    public static void processRecords(List<Account> newList, Map<Id, Account> oldMap) {
        if (newList == null || newList.isEmpty()) {
            return;
        }
        updateCustomerTiers(newList);
    }

    private static void updateCustomerTiers(List<Account> accounts) {
        List<Account> accountsToUpdate = new List<Account>();
        for (Account acc : accounts) {
            try {
                System.debug(
                    LoggingLevel.DEBUG,
                    'Processing Account: ' +
                        acc.Id +
                        '\nPremium: ' +
                        acc.get(PREMIUM_FIELD) +
                        '\nPolicy Density: ' +
                        acc.get(POLICY_DENSITY_FIELD) +
                        '\nCross Sell: ' +
                        acc.get(CROSS_SELL_FIELD)
                );

                RI_CustomerTierCalculator.TierCriteria criteria = buildCriteriaFromAccount(acc);
                String newTier = RI_CustomerTierCalculator.calculateTier(criteria);

                System.debug(LoggingLevel.DEBUG, 'Calculated Tier: ' + newTier + ' for Account: ' + acc.Id);

                if (shouldUpdateTier(acc, newTier)) {
                    System.debug(
                        LoggingLevel.DEBUG,
                        'Adding account for update. Old tier: ' + acc.get(TIER_FIELD) + ', New tier: ' + newTier
                    );
                    accountsToUpdate.add(buildAccountForUpdate(acc.Id, newTier));
                } else {
                    System.debug(
                        LoggingLevel.DEBUG,
                        'No tier update needed. Current tier: ' +
                            acc.get(TIER_FIELD) +
                            ' matches calculated tier: ' +
                            newTier
                    );
                }
            } catch (Exception e) {
                System.debug(
                    LoggingLevel.ERROR,
                    'Error processing Account ' + acc.Id + ': ' + e.getMessage() + '\n' + e.getStackTraceString()
                );
            }
        }

        if (!accountsToUpdate.isEmpty()) {
            System.debug(LoggingLevel.DEBUG, 'Updating ' + accountsToUpdate.size() + ' accounts with new tiers');
            if (!hasUpdatePermission()) {
                System.debug(LoggingLevel.ERROR, 'User does not have permission to update Account records');
                return;
            }
            try {
                update accountsToUpdate;
                System.debug(LoggingLevel.DEBUG, 'Successfully updated account tiers');
            } catch (DmlException e) {
                System.debug(
                    LoggingLevel.ERROR,
                    'Failed to update accounts: ' + e.getMessage() + '\n' + e.getStackTraceString()
                );
            }
        } else {
            System.debug(LoggingLevel.DEBUG, 'No accounts need tier updates');
        }
    }

    private static RI_CustomerTierCalculator.TierCriteria buildCriteriaFromAccount(Account acc) {
        String premium = normalize(acc.get(PREMIUM_FIELD));
        String policyDensity = normalize(acc.get(POLICY_DENSITY_FIELD));
        String crossSell = normalize(acc.get(CROSS_SELL_FIELD));

        System.debug(
            LoggingLevel.DEBUG,
            'Building criteria from Account - Premium: ' +
                premium +
                ', Policy Density: ' +
                policyDensity +
                ', Cross Sell: ' +
                crossSell
        );

        return new RI_CustomerTierCalculator.TierCriteria(premium, policyDensity, crossSell);
    }

    private static String normalize(Object value) {
        return value != null ? String.valueOf(value).toLowerCase().trim() : null;
    }

    private static Boolean shouldUpdateTier(Account acc, String newTier) {
        return acc.get(TIER_FIELD) != newTier;
    }

    private static Account buildAccountForUpdate(Id accId, String newTier) {
        return new Account(Id = accId, Customer_Tier__c = newTier);
    }

    private static Boolean hasUpdatePermission() {
        return Schema.sObjectType.Account.isUpdateable() &&
            Schema.sObjectType.Account.fields.getMap().get(TIER_FIELD).getDescribe().isUpdateable();
    }
}
