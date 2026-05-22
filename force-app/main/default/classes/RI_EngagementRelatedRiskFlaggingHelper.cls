/**
 * @description Helper class for engagement-related risk flagging
 */
public with sharing class RI_EngagementRelatedRiskFlaggingHelper {
    private static final Integer NO_CONTACT_WINDOW_DAYS = 180;

    /**
     * @description Processes engagement-related risk flags for a list of policies
     * @param scope List of policies to evaluate
     * @param policiesToUpdate Map of policies to update
     * @return Map of policies to update
     */
    public static Map<Id, VRNA__Policy__c> processEngagementRelatedRiskFlags(
        List<VRNA__Policy__c> scope,
        Map<Id, VRNA__Policy__c> policiesToUpdate
    ) {
        if (scope == null || scope.isEmpty()) {
            return policiesToUpdate;
        }

        Set<Id> accountIds = new Set<Id>();

        // Extract account IDs from policies
        for (VRNA__Policy__c policy : scope) {
            if (policy.VRNA__Account__c != null) {
                accountIds.add(policy.VRNA__Account__c);
            }
        }

        // Return early if no account IDs found
        if (accountIds.isEmpty()) {
            return policiesToUpdate;
        }

        Map<Id, Account> accountsMap = fetchAccountsWithContacts(accountIds);
        Set<Id> accountsWithRecentContact = getAccountsWithRecentContact(accountIds);

        // Loop through policies and flag engagement-related risks
        for (VRNA__Policy__c policy : scope) {
            Account account = accountsMap.get(policy.VRNA__Account__c);
            if (account == null) {
                continue;
            }

            Set<String> newFlags = evaluateEngagementRelatedRiskFlags(policy, account, accountsWithRecentContact);
            String existingFlags = policy.Engagement_Related_Risk__c;

            if (RI_PolicyRiskFlagging.isNotEqual(newFlags, existingFlags)) {
                List<String> newRiskFlags = new List<String>(newFlags);
                newRiskFlags.sort();
                String newSortedRiskFlags = String.join(newRiskFlags, ';');

                VRNA__Policy__c updatedPolicy = RI_PolicyRiskFlagging.getOrCreateUpdatedPolicy(
                    policy.Id,
                    policiesToUpdate
                );
                updatedPolicy.Engagement_Related_Risk__c = newSortedRiskFlags;
            }
        }

        return policiesToUpdate;
    }

    /**
     * @description Fetches accounts with their related valid contacts in a single query
     * @param accountIds Set of account IDs
     * @return Map of account IDs to account records with contacts
     */
    public static Map<Id, Account> fetchAccountsWithContacts(Set<Id> accountIds) {
        if (!Schema.sObjectType.Account.isAccessible() || !Schema.sObjectType.Contact.isAccessible()) {
            return new Map<Id, Account>();
        } else {
            return new Map<Id, Account>(
                [
                    SELECT
                        Id,
                        VRNA__Email__c,
                        Phone,
                        (
                            SELECT Id, Email, Phone
                            FROM Contacts
                            WHERE Email != NULL AND Phone != NULL
                        )
                    FROM Account
                    WHERE Id IN :accountIds
                ]
            );
        }
    }

    /**
     * @description Returns the set of Account Ids that have had any inbound or outbound
     * contact (Call_Log__c, Task, or EmailMessage) in the last NO_CONTACT_WINDOW_DAYS.
     *
     * @param accountIds Set of account IDs to evaluate
     * @return Set of account IDs that have at least one recent contact event
     */
    private static Set<Id> getAccountsWithRecentContact(Set<Id> accountIds) {
        Set<Id> result = new Set<Id>();
        if (accountIds == null || accountIds.isEmpty()) {
            return result;
        }

        DateTime windowStart = DateTime.now().addDays(-NO_CONTACT_WINDOW_DAYS);

        // 1. Call_Log__c — captures both inbound and outbound calls
        if (Schema.sObjectType.Call_Log__c.isAccessible()) {
            for (Call_Log__c c : [
                SELECT Account__c
                FROM Call_Log__c
                WHERE Account__c IN :accountIds AND CreatedDate >= :windowStart
            ]) {
                if (c.Account__c != null) {
                    result.add(c.Account__c);
                }
            }
        }

        // 2. Task — covers Email / Call / SMS / generic activities (any direction)
        if (Schema.sObjectType.Task.isAccessible()) {
            for (Task t : [
                SELECT WhatId
                FROM Task
                WHERE WhatId IN :accountIds AND CreatedDate >= :windowStart
            ]) {
                if (t.WhatId != null) {
                    result.add(t.WhatId);
                }
            }
        }

        // 3. EmailMessage via EmailMessageRelation — catches emails not surfaced as Tasks
        if (Schema.sObjectType.EmailMessageRelation.isAccessible()) {
            for (EmailMessageRelation emr : [
                SELECT EmailMessage.RelatedToId
                FROM EmailMessageRelation
                WHERE EmailMessage.RelatedToId IN :accountIds AND EmailMessage.CreatedDate >= :windowStart
            ]) {
                if (emr.EmailMessage != null && emr.EmailMessage.RelatedToId != null) {
                    result.add((Id) emr.EmailMessage.RelatedToId);
                }
            }
        }

        return result;
    }

    /**
     * @description Evaluates engagement-related risk flags for a policy
     * @param policy Policy to evaluate
     * @param account Account related to the policy with contacts
     * @param accountsWithRecentContact Set of account IDs that have had recent contact
     * @return Set of risk flags
     */
    private static Set<String> evaluateEngagementRelatedRiskFlags(
        VRNA__Policy__c policy,
        Account account,
        Set<Id> accountsWithRecentContact
    ) {
        Set<String> riskFlags = new Set<String>();

        // Maintain existing risk flags
        if (!String.isBlank(policy.Engagement_Related_Risk__c)) {
            riskFlags.addAll(policy.Engagement_Related_Risk__c.split(';'));
        }

        // Handle Missing_Contact_Information flag
        handleMissingContactInformationFlag(account, riskFlags);

        // Handle No_Recent_Contact flag
        handleRecentContactFlag(policy, accountsWithRecentContact, riskFlags);

        return riskFlags;
    }

    /**
     * @description Handles the Missing_Contact_Information flag
     * @param account Account related to the policy with contacts
     * @param riskFlags Set of risk flags
     */
    private static void handleMissingContactInformationFlag(Account account, Set<String> riskFlags) {
        Boolean hasMissingContactInfo =
            String.isBlank(account.VRNA__Email__c) ||
            String.isBlank(account.Phone) ||
            account.Contacts == null ||
            account.Contacts.isEmpty();

        if (hasMissingContactInfo) {
            riskFlags.add('Missing_Contact_Information');
        } else {
            riskFlags.remove('Missing_Contact_Information');
        }
    }

    /**
     * @description Handles the No_Recent_Contact flag.
     * Set when the policy's Account has had no Call_Log / Task / Email activity
     * in the last 180 days.
     *
     * @param policy Policy to evaluate
     * @param accountsWithRecentContact Set of account IDs that have had recent contact
     * @param riskFlags Set of risk flags
     */
    private static void handleRecentContactFlag(
        VRNA__Policy__c policy,
        Set<Id> accountsWithRecentContact,
        Set<String> riskFlags
    ) {
        Boolean hasRecentContact =
            policy.VRNA__Account__c != null && accountsWithRecentContact.contains(policy.VRNA__Account__c);

        if (hasRecentContact) {
            riskFlags.remove('No_Recent_Contact');
        } else {
            riskFlags.add('No_Recent_Contact');
        }
    }
}
