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
        return new Map<Id, Account>(
            [
                SELECT Id, VRNA__Email__c, Phone
                FROM Account
                WHERE Id IN :accountIds
            ]
        );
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

            Set<String> riskFlags = evaluateEngagementRelatedRiskFlags(policy, account, accountContactsMap);
            String newRiskFlags = String.join(new List<String>(riskFlags), ';');

            // Update the policy only if the risk flags have changed
            if (newRiskFlags != policy.Engagement_Related_Risk__c) {
                policy.Engagement_Related_Risk__c = newRiskFlags;
                policiesToUpdate.add(policy);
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
        if (policy.Engagement_Related_Risk__c != null) {
            riskFlags.addAll(policy.Engagement_Related_Risk__c.split(';'));
        }

        // Check for missing contact information
        if (account.VRNA__Email__c == null || account.Phone == null) {
            riskFlags.add('Missing_Contact_Information');
        }

        // Check if the account has any valid contacts
        if (
            accountContactsMap == null ||
            accountContactsMap.get(account.Id) == null ||
            accountContactsMap.get(account.Id).isEmpty()
        ) {
            riskFlags.add('Missing_Contact_Information');
        }

        return riskFlags;
    }
}
