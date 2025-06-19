/**
 * @description Trigger handler for Contact object
 */
public with sharing class RI_ContactTriggerHandler {
    /**
     * @description Interface for handling trigger events
     */
    interface HandleTrigger {
        /**
         * @description Handles the trigger event for Contact records
         * @param history List of old Contact records
         * @param current List of new Contact records
         */
        void handle(Contact[] history, Contact[] current);
    }

    /**
     * @description Map of trigger context to handler class type
     */
    static Map<String, Type> handlerMap = new Map<String, Type>{
        'AFTER_UPDATE' => AfterUpdate.class,
        'AFTER_DELETE' => AfterDelete.class
    };

    /**
     * @description Executes the trigger handler
     * @param history List of old Contact records
     * @param current List of new Contact records
     */
    public static void execute(Contact[] history, Contact[] current) {
        String key =
            (Trigger.isBefore ? 'BEFORE_' : 'AFTER_') +
            (Trigger.isInsert ? 'INSERT' : Trigger.isUpdate ? 'UPDATE' : Trigger.isDelete ? 'DELETE' : 'UNDELETE');

        if (handlerMap.containsKey(key)) {
            ((HandleTrigger) (handlerMap.get(key).newInstance())).handle(history, current);
        }
    }

    /**
     * @description Handler for after update trigger
     */
    public with sharing class AfterUpdate implements HandleTrigger {
        /**
         * @description Handles the trigger event for Contact records
         * @param history List of old Contact records
         * @param current List of new Contact records
         */
        public void handle(Contact[] history, Contact[] current) {
            Set<Id> accountIdsWithEmptyEmailOrPhoneOnContact = new Set<Id>();
            Map<Id, Contact> historyMap = new Map<Id, Contact>(history);
            for (Contact contact : current) {
                if (
                    contact.Phone != historyMap.get(contact.Id).Phone ||
                    contact.Email != historyMap.get(contact.Id).Email
                ) {
                    if (String.isBlank(contact.Phone) || String.isBlank(contact.Email)) {
                        accountIdsWithEmptyEmailOrPhoneOnContact.add(contact.AccountId);
                    }
                }
            }

            if (!accountIdsWithEmptyEmailOrPhoneOnContact.isEmpty()) {
                List<VRNA__Policy__c> policies = getAllPoliciesAssociatedToAccounts(
                    accountIdsWithEmptyEmailOrPhoneOnContact
                );
                if (!policies.isEmpty()) {
                    RI_PolicyRiskFlagging.evaluateAndFlagEngagementRelatedRisk(policies);
                }
            }
        }
    }

    /**
     * @description Handler for after delete trigger
     */
    public with sharing class AfterDelete implements HandleTrigger {
        /**
         * @description Handles the trigger event for Contact records
         * @param history List of old Contact records
         * @param current List of new Contact records
         */
        public void handle(Contact[] history, Contact[] current) {
            Set<Id> accountIdsOfDeletedContact = new Set<Id>();
            for (Contact contact : history) {
                accountIdsOfDeletedContact.add(contact.AccountId);
            }

            if (!accountIdsOfDeletedContact.isEmpty()) {
                List<VRNA__Policy__c> policies = getAllPoliciesAssociatedToAccounts(accountIdsOfDeletedContact);

                if (!policies.isEmpty()) {
                    RI_PolicyRiskFlagging.evaluateAndFlagEngagementRelatedRisk(policies);
                }
            }
        }
    }

    /**
     * @description Fetches all policies associated to accounts
     * @param accountIds Set of account IDs
     * @return List<VRNA__Policy__c> List of associated policies
     */
    private static List<VRNA__Policy__c> getAllPoliciesAssociatedToAccounts(Set<Id> accountIds) {
        if (!Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
            return new List<VRNA__Policy__c>();
        } else {
            return [
                SELECT Id, VRNA__Account__c, Engagement_Related_Risk__c, Risk_Review_Call_Outcome_Logged__c
                FROM VRNA__Policy__c
                WHERE VRNA__Account__c IN :accountIds AND CCV_Policy__c = FALSE
            ];
        }
    }
}
