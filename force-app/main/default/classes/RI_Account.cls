/**
 * @class RI_Account
 * @description Handler class for Account trigger events. This class implements a trigger pattern
 *              to handle different trigger contexts (before insert, after insert, etc.) for Account records.
 *              It manages address verification, NIPR synchronization, and account sharing functionality.
 *
 * @author Binod Mishra
 * @created 2024
 */
@SuppressWarnings('PMD.EmptyStatementBlock')
public with sharing class RI_Account {
    /**
     * @description Flag to prevent recursive address verification
     */
    public static Boolean addressVerified = false;

    /**
     * @description Interface for handling trigger events
     */
    interface HandleTrigger {
        /**
         * @description Handles the trigger event for Account records
         * @param history List of old Account records
         * @param current List of new Account records
         */
        void handle(Account[] history, Account[] current);
    }

    /**
     * @description Map of trigger context to handler class type
     */
    static Map<String, Type> handlerMap = new Map<String, Type>{
        'AFTER_INSERT' => AfterInsert.class,
        'AFTER_UPDATE' => AfterUpdate.class,
        'BEFORE_INSERT' => BeforeInsert.class,
        'BEFORE_UPDATE' => BeforeUpdate.class
    };

    /**
     * @description Executes the appropriate trigger handler based on the trigger context
     * @param history List of old Account records
     * @param current List of new Account records
     */
    public static void execute(Account[] history, Account[] current) {
        String key =
            (Trigger.isBefore ? 'BEFORE_' : 'AFTER_') +
            (Trigger.isInsert ? 'INSERT' : Trigger.isUpdate ? 'UPDATE' : Trigger.isDelete ? 'DELETE' : 'UNDELETE');

        if (handlerMap.containsKey(key)) {
            ((HandleTrigger) (handlerMap.get(key).newInstance())).handle(history, current);
        }
    }

    /**
     * @description Handler class for after insert trigger events
     */
    public with sharing class AfterInsert implements HandleTrigger {
        /**
         * @description Handles the after insert trigger event
         * @param history List of old Account records (empty for insert)
         * @param current List of new Account records to be inserted
         */
        public void handle(Account[] history, Account[] current) {
            // populateCountyFieldInAccountOnInsert(current);
            // if (!Test.isRunningTest()) {
            //     RI_AccountShare_Helper.shareAccountsWithAgencyMembers(current);
            // }
            //Handle NIPR sync for employee account
            // Set<Id> accountIds = new Set<Id>();
            // for (Account account : current) {
            //     accountIds.add(account.Id);
            // }
            // RI_EmployeeAccountNIPRSync.syncNIPR(accountIds);

            // Trigger customer segmentation calculation for new accounts
            // RI_CustomerSegmentationTriggerHelper.triggerSegmentationForNewAccounts(accountIds);
        }
    }

    /**
     * @description Handler class for before insert trigger events
     */
    public with sharing class BeforeInsert implements HandleTrigger {
        /**
         * @description Handles the before insert trigger event
         * @param history List of old Account records (empty for insert)
         * @param current List of new Account records to be inserted
         */
        public void handle(Account[] history, Account[] current) {
            // RI_AccountCustomerTierHandler.processRecords(current, null);
            populateNormalizedPhoneField(null, current);
        }
    }

    /**
     * @description Handler class for before insert trigger events
     */
    public with sharing class BeforeUpdate implements HandleTrigger {
        /**
         * @description Handles the before insert trigger event
         * @param history List of old Account records (empty for insert)
         * @param current List of new Account records to be inserted
         */
        public void handle(Account[] history, Account[] current) {
            Map<Id, Account> historyMap = new Map<Id, Account>(history);
            // RI_AccountCustomerTierHandler.processRecords(current, history);
            populateNormalizedPhoneField(historyMap, current);
        }
    }

    /**
     * @description Handler class for after update trigger events
     */
    public with sharing class AfterUpdate implements HandleTrigger {
        /**
         * @description Handles the after update trigger event
         * @param history List of old Account records
         * @param current List of new Account records
         */
        public void handle(Account[] history, Account[] current) {
            // Process address updates and NIPR sync
            // populateCountyFieldInAccountOnAddressUpdate(history, current);
            // handleNIPR(history, current);

            // Map<Id, Account> historyMap = new Map<Id, Account>(history);
            // List<Account> ownerUpdatedAccounts = new List<Account>();
            // Set<Id> accountIdsWithEmptyEmailOrPhone = new Set<Id>();

            // // Process each account update
            // for (Account account : current) {
            //     Account oldAccount = historyMap.get(account.Id);

            //     // Check owner changes
            //     if (account.OwnerId != oldAccount.OwnerId) {
            //         ownerUpdatedAccounts.add(account);
            //     }

            //     // Check contact info changes
            //     Boolean contactInfoChanged =
            //         account.Phone != oldAccount.Phone ||
            //         account.VRNA__Email__c != oldAccount.VRNA__Email__c;
            //     Boolean hasEmptyContactInfo = String.isBlank(account.Phone) || String.isBlank(account.VRNA__Email__c);

            //     if (contactInfoChanged && hasEmptyContactInfo) {
            //         accountIdsWithEmptyEmailOrPhone.add(account.Id);
            //     }
            // }

            // Process owner updates
            // if (!ownerUpdatedAccounts.isEmpty()) {
            //     RI_AccountShare_Helper.shareAccountsWithAgencyMembers(ownerUpdatedAccounts);
            // }

            // Process empty contact info
            // if (!accountIdsWithEmptyEmailOrPhone.isEmpty()) {
            //     List<VRNA__Policy__c> policies = getAllPoliciesAssociatedToAccounts(accountIdsWithEmptyEmailOrPhone);
            //     if (!policies.isEmpty()) {
            //         RI_PolicyRiskFlagging.evaluateAndFlagEngagementRelatedRisk(policies);
            //     }
            // }

            // Trigger customer segmentation calculation for updated accounts
            // RI_CustomerSegmentationTriggerHelper.triggerSegmentationForUpdatedAccounts(current, history);
        }
    }

    /**
     * @description Handles NIPR synchronization for employee accounts
     * @param oldAccounts List of old Account records
     * @param newAccounts List of new Account records
     */
    // private static void handleNIPR(Account[] oldAccounts, Account[] newAccounts) {
    //     Map<Id, Account> oldMap = new Map<Id, Account>(oldAccounts);
    //     Set<Id> changedAccounts = new Set<Id>();

    //     for (Account acc : newAccounts) {
    //         Account oldAcc = oldMap.get(acc.Id);
    //         if (oldAcc != null && acc.National_Producer_Number__c != oldAcc.National_Producer_Number__c) {
    //             changedAccounts.add(acc.Id);
    //         }
    //     }

    //     if (changedAccounts.isEmpty()) {
    //         return;
    //     }
    //     //Handle NIPR sync for employee account
    //     RI_EmployeeAccountNIPRSync.syncNIPR(changedAccounts);
    // }

    /**
     * @description Returns all policies associated to the given accounts
     * @param accountIds Set of Account IDs to query policies for
     * @return List<VRNA__Policy__c> List of associated policies
     */
    // private static List<VRNA__Policy__c> getAllPoliciesAssociatedToAccounts(Set<Id> accountIds) {
    //     if (!Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
    //         return new List<VRNA__Policy__c>();
    //     } else {
    //         return [
    //             SELECT Id, VRNA__Account__c, Engagement_Related_Risk__c, Risk_Review_Call_Outcome_Logged__c
    //             FROM VRNA__Policy__c
    //             WHERE VRNA__Account__c IN :accountIds AND CCV_Policy__c = FALSE
    //         ];
    //     }
    // }

    /**
     * @description Populates County field in Account object by making API call to Google
     * @param accountListNew List of new Account records
     */
    // private static void populateCountyFieldInAccountOnInsert(Account[] accountListNew) {
    //     Set<Id> accountIds = new Set<Id>();
    //     for (Account account : accountListNew) {
    //         if (
    //             String.isNotBlank(account.ShippingStreet) &&
    //             String.isNotBlank(account.ShippingCity) &&
    //             String.isNotBlank(account.ShippingStateCode) &&
    //             String.isNotBlank(account.ShippingPostalCode)
    //         ) {
    //             accountIds.add(account.Id);
    //         }
    //     }
    //     if (!accountIds.isEmpty()) {
    //         RI_AddressVerificationService.processAddressVerifications('Account', accountIds);
    //     }
    // }

    /**
     * @description Populates County field in Account object by making API call to Google
     * @param accountListOld List of old Account records
     * @param accountListNew List of new Account records
     */
    // private static void populateCountyFieldInAccountOnAddressUpdate(
    //     Account[] accountListOld,
    //     Account[] accountListNew
    // ) {
    //     if (addressVerified) {
    //         return;
    //     }
    //     Set<Id> accountIds = new Set<Id>();
    //     Map<Id, Account> oldAccountMap = new Map<Id, Account>(accountListOld);

    //     for (Account account : accountListNew) {
    //         if (
    //             account.ShippingStreet != oldAccountMap.get(account.Id).ShippingStreet &&
    //             account.ShippingCity != oldAccountMap.get(account.Id).ShippingCity &&
    //             account.ShippingStateCode != oldAccountMap.get(account.Id).ShippingStateCode &&
    //             account.ShippingPostalCode != oldAccountMap.get(account.Id).ShippingPostalCode
    //         ) {
    //             accountIds.add(account.Id);
    //         }
    //     }
    //     if (!accountIds.isEmpty()) {
    //         RI_AddressVerificationService.processAddressVerifications('Account', accountIds);
    //     }
    // }

    /**
     * @description Populates the Normalized_Phone__c field in the Account object
     * @param oldMap Map of old Account records
     * @param accounts List of new Account records
     */
    private static void populateNormalizedPhoneField(Map<Id, Account> oldMap, Account[] accounts) {
        if (accounts == null || accounts.isEmpty()) {
            return;
        }
        for (Account account : accounts) {
            Account oldAccount = oldMap != null ? oldMap.get(account.Id) : null;
            if (oldAccount == null && String.isNotBlank(account.Phone)) {
                account.Normalized_Phone__c = RI_PhoneUtility.stripFormatting(account.Phone);
            }
            if (oldAccount != null && account.Phone != oldAccount.Phone) {
                account.Normalized_Phone__c = RI_PhoneUtility.stripFormatting(account.Phone);
            }
        }
    }
}
