/**
 * @description Helper class for engagement-related risk flagging
 */
public with sharing class RI_EngagementRelatedRiskFlaggingHelper {
    /**
     * @description Fetches accounts related to given policies
     * @param accountIds Set of account IDs
     * @return Map of account IDs to account records
     */
    public static Map<Id, Account> fetchPoliciesRelatedAccounts(Set<Id> accountIds) {
        if (!Schema.sObjectType.Account.isAccessible()) {
            return new Map<Id, Account>();
        } else {
            return new Map<Id, Account>(
                [
                    SELECT Id, VRNA__Email__c, Phone
                    FROM Account
                    WHERE Id IN :accountIds
                ]
            );
        }
    }

    /**
     * @description Fetches list of valid contacts (with both email and phone), related to given accounts
     * @param accountIds Set of account IDs
     * @return Map of account IDs to list of related valid contact records
     */
    public static Map<Id, List<Contact>> fetchAccountContactsMap(Set<Id> accountIds) {
        Map<Id, List<Contact>> accountContactsMap = new Map<Id, List<Contact>>();

        if (!Schema.sObjectType.Contact.isAccessible()) {
            return accountContactsMap;
        } else {
            for (Contact contact : [
                SELECT Id, AccountId, Email, Phone
                FROM Contact
                WHERE AccountId IN :accountIds AND Email != NULL AND Phone != NULL
            ]) {
                if (!accountContactsMap.containsKey(contact.AccountId)) {
                    accountContactsMap.put(contact.AccountId, new List<Contact>());
                }
                accountContactsMap.get(contact.AccountId).add(contact);
            }

            return accountContactsMap;
        }
    }

    /**
     * @description Updates engagement-related risk flags on policies based on account data
     * @param policies List of policies
     * @param accountsMap Map of account IDs to account records
     * @param accountContactsMap Map of account IDs to list of contacts
     */
    public static void updateEngagementRelatedRiskFlags(
        List<VRNA__Policy__c> policies,
        Map<Id, Account> accountsMap,
        Map<Id, List<Contact>> accountContactsMap
    ) {
        if (!Schema.sObjectType.VRNA__Policy__c.isUpdateable()) {
            return;
        }

        List<VRNA__Policy__c> policiesToUpdate = new List<VRNA__Policy__c>();

        // Loop through policies and flag engagement-related risks
        for (VRNA__Policy__c policy : policies) {
            Account account = accountsMap.get(policy.VRNA__Account__c);
            if (account == null) {
                continue;
            }

            List<String> newRiskFlags = new List<String>(
                evaluateEngagementRelatedRiskFlags(policy, account, accountContactsMap)
            );
            newRiskFlags.sort();
            String newSortedRiskFlags = String.join(newRiskFlags, ';');

            List<String> existingRiskFlags = policy.Engagement_Related_Risk__c != null
                ? policy.Engagement_Related_Risk__c.split(';')
                : new List<String>();
            existingRiskFlags.sort();
            String existingSortedRiskFlags = String.join(existingRiskFlags, ';');

            // Update the policy only if the risk flags have changed
            if (newSortedRiskFlags != existingSortedRiskFlags) {
                VRNA__Policy__c updatedPolicy = new VRNA__Policy__c(
                    Id = policy.Id,
                    Engagement_Related_Risk__c = newSortedRiskFlags
                );
                policiesToUpdate.add(updatedPolicy);
            }
        }

        if (!policiesToUpdate.isEmpty()) {
            update policiesToUpdate;
        }
    }

    /**
     * @description Evaluates engagement-related risk flags for a policy
     * @param policy Policy to evaluate
     * @param account account related to the policy
     * @param accountContactsMap Map of account IDs to the list of contacts
     * @return Set of risk flags
     */
    private static Set<String> evaluateEngagementRelatedRiskFlags(
        VRNA__Policy__c policy,
        Account account,
        Map<Id, List<Contact>> accountContactsMap
    ) {
        Set<String> riskFlags = new Set<String>();

        // Maintain existing risk flags
        if (!String.isBlank(policy.Engagement_Related_Risk__c)) {
            riskFlags.addAll(policy.Engagement_Related_Risk__c.split(';'));
        }

        // Handle Missing_Contact_Information flag
        handleMissingContactInformationFlag(account, accountContactsMap, riskFlags);

        // Handle No_Recent_Contact flag
        handleRecentContactFlag(policy, riskFlags);

        return riskFlags;
    }

    /**
     * @description Handles the Missing_Contact_Information flag
     * @param account Account related to the policy
     * @param accountContactsMap Map of account IDs to the list of contacts
     * @param riskFlags Set of risk flags
     */
    private static void handleMissingContactInformationFlag(
        Account account,
        Map<Id, List<Contact>> accountContactsMap,
        Set<String> riskFlags
    ) {
        Boolean hasMissingContactInfo =
            String.isBlank(account.VRNA__Email__c) ||
            String.isBlank(account.Phone) ||
            accountContactsMap == null ||
            accountContactsMap.get(account.Id) == null ||
            accountContactsMap.get(account.Id).isEmpty();

        if (hasMissingContactInfo) {
            riskFlags.add('Missing_Contact_Information');
        } else {
            riskFlags.remove('Missing_Contact_Information');
        }
    }

    /**
     * @description Handles the No_Recent_Contact flag
     * @param policy Policy to evaluate
     * @param riskFlags Set of risk flags
     */
    private static void handleRecentContactFlag(VRNA__Policy__c policy, Set<String> riskFlags) {
        Boolean wasContacted = policy.Risk_Review_Call_Outcome_Logged__c == 'Connected';

        if (wasContacted) {
            riskFlags.remove('No_Recent_Contact');
        } else {
            riskFlags.add('No_Recent_Contact');
        }
    }
}
