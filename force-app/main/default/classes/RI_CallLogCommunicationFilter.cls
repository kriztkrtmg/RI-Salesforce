/**
 * @description This class handles filtering logic for account-to-contact mapping
 *              for insured communication eligibility. Extracted from RI_CallLogCommunication
 *              to reduce cyclomatic complexity.
 *
 * @author Kishan
 */
public with sharing class RI_CallLogCommunicationFilter {
    // Constants
    private static final String RENEGADE_INSURANCE_AGENCY = 'Renegade Insurance';

    /**
     * @description Filters account-to-contact mapping based on communication eligibility criteria
     * @param accountToContactMap Original account to contact mapping
     * @return Filtered map of account ID to contact ID for eligible accounts
     */
    public static Map<Id, Id> filterAccountToContactMap(Map<Id, Id> accountToContactMap) {
        if (accountToContactMap.isEmpty()) {
            return new Map<Id, Id>();
        }

        // Single query to get all required data with joins
        Map<Id, AccountData> accountDataMap = getAccountDataWithProducers(accountToContactMap.keySet());

        // Apply filtering criteria efficiently
        return applyEfficientFiltering(accountToContactMap, accountDataMap);
    }

    /**
     * @description Gets account data with producer information in a single efficient query
     * @param accountIds Set of account IDs to query
     * @return Map of account ID to AccountData wrapper
     */
    private static Map<Id, AccountData> getAccountDataWithProducers(Set<Id> accountIds) {
        Map<Id, AccountData> accountDataMap = new Map<Id, AccountData>();

        if (!Schema.sObjectType.Account.isAccessible()) {
            return accountDataMap;
        }

        // First get accounts with their primary producer info
        Map<Id, Account> accountMap = new Map<Id, Account>(
            [
                SELECT Id, Automated_Insured_Communication__c, VRNA__Primary_Producer__c
                FROM Account
                WHERE Id IN :accountIds AND Agency__c != :RENEGADE_INSURANCE_AGENCY
            ]
        );

        // Collect unique producer IDs to minimize the second query
        Set<Id> producerIds = new Set<Id>();
        for (Account acc : accountMap.values()) {
            if (acc.VRNA__Primary_Producer__c != null) {
                producerIds.add(acc.VRNA__Primary_Producer__c);
            }
        }

        // Get set of eligible producer IDs
        Set<Id> eligibleProducerIds = getProducerEligibilitySet(producerIds);

        // Process accounts efficiently
        for (Account acc : accountMap.values()) {
            Boolean hasEligibleProducer =
                acc.VRNA__Primary_Producer__c == null || eligibleProducerIds.contains(acc.VRNA__Primary_Producer__c);

            accountDataMap.put(
                acc.Id,
                new AccountData(acc.Automated_Insured_Communication__c == true, hasEligibleProducer)
            );
        }

        return accountDataMap;
    }

    /**
     * @description Gets producer eligibility set efficiently
     * @param producerIds Set of producer IDs to check
     * @return Set of eligible producer IDs
     */
    private static Set<Id> getProducerEligibilitySet(Set<Id> producerIds) {
        Set<Id> eligibleProducerIds = new Set<Id>();

        if (producerIds.isEmpty() || !Schema.sObjectType.Account.isAccessible()) {
            return eligibleProducerIds;
        }

        // Query only eligible producers directly in WHERE clause
        for (Account employeeAccount : [
            SELECT VRNA__Producers_User_Record__c
            FROM Account
            WHERE
                VRNA__Producers_User_Record__c IN :producerIds
                AND VRNA__Active_Employee__c = TRUE
                AND RecordType.DeveloperName = 'Employee'
                AND Automated_Insured_Communication__c = TRUE
        ]) {
            eligibleProducerIds.add(employeeAccount.VRNA__Producers_User_Record__c);
        }

        return eligibleProducerIds;
    }

    /**
     * @description Applies filtering criteria efficiently using pre-processed data
     * @param accountToContactMap Original account to contact mapping
     * @param accountDataMap Pre-processed account eligibility data
     * @return Filtered map of account ID to contact ID
     */
    private static Map<Id, Id> applyEfficientFiltering(
        Map<Id, Id> accountToContactMap,
        Map<Id, AccountData> accountDataMap
    ) {
        Map<Id, Id> filteredMap = new Map<Id, Id>();

        for (Id accountId : accountToContactMap.keySet()) {
            AccountData data = accountDataMap.get(accountId);
            if (data != null && data.isEligible()) {
                filteredMap.put(accountId, accountToContactMap.get(accountId));
            }
        }

        return filteredMap;
    }

    /**
     * @description Wrapper class to hold account eligibility data efficiently
     */
    public class AccountData {
        private Boolean hasAutomatedCommunication;
        private Boolean hasEligibleProducer;

        /**
         * @description Constructor for AccountData
         * @param hasAutomatedCommunication Whether account has automated communication enabled
         * @param hasEligibleProducer Whether account has an eligible producer
         */
        public AccountData(Boolean hasAutomatedCommunication, Boolean hasEligibleProducer) {
            this.hasAutomatedCommunication = hasAutomatedCommunication;
            this.hasEligibleProducer = hasEligibleProducer;
        }

        /**
         * @description Determines if account is eligible for communication
         * @return Boolean indicating eligibility status
         */
        public Boolean isEligible() {
            return hasAutomatedCommunication && hasEligibleProducer;
        }
    }
}
