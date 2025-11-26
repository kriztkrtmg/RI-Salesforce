/**
 * @description Service class for Lead Bank account-related operations
 * @author Lead Bank Team
 * @group Lead Bank
 */
public without sharing class RI_LeadBankAccountService {
    /**
     * @description Checks which accounts have multiple Lead Bank policies (for Bundle Lead tag)
     * @param accountIds Set of Account IDs to check
     * @return Map<Id, Boolean> Map of Account ID to Boolean (true if account has multiple Lead Bank policies)
     */
    public static Map<Id, Boolean> getAccountsWithMultiplePolicies(Set<Id> accountIds) {
        Map<Id, Boolean> result = new Map<Id, Boolean>();

        if (accountIds.isEmpty()) {
            return result;
        }

        // CRUD check before query
        if (!Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
            return result;
        }

        // Aggregate query to count policies per account
        List<AggregateResult> aggResults = [
            SELECT VRNA__Account__c accountId, COUNT(Id) policyCount
            FROM VRNA__Policy__c
            WHERE
                VRNA__Account__c IN :accountIds
                AND ((VRNA__Account__r.VRNA__Referral_Source__c = 'Renegade Website'
                AND VRNA__Status__c IN ('Pre-Qualification', 'Quoting'))
                OR Creation_Source__c = 'Lead Bank')
            GROUP BY VRNA__Account__c
        ];

        processAggregateResults(aggResults, result, accountIds);

        return result;
    }

    /**
     * @description Processes aggregate results and initializes account map
     * @param aggResults Aggregate results from query
     * @param result Map to populate
     * @param accountIds Set of all account IDs
     */
    private static void processAggregateResults(
        List<AggregateResult> aggResults,
        Map<Id, Boolean> result,
        Set<Id> accountIds
    ) {
        for (AggregateResult agg : aggResults) {
            Id accountId = (Id) agg.get('accountId');
            Integer count = (Integer) agg.get('policyCount');
            result.put(accountId, count > 1);
        }

        // Initialize accounts with single policy as false
        for (Id accountId : accountIds) {
            if (!result.containsKey(accountId)) {
                result.put(accountId, false);
            }
        }
    }
}