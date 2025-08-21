/**
 * @description       : Helper class for RI_PartnerScheduler to reduce cyclomatic complexity
 * @author            : Sushant Babu Luitel
 * @group             :
 * @last modified on  : 08-20-2025
 * @last modified by  : Ranjan Koirala
 **/
public with sharing class RI_PartnerSchedulerHelper {
    /**
     * @description Data container for partner statistics
     */
    public class PartnerStatistics {
        public Map<Id, List<Account>> partnerToAccountsMap;
        public Map<Id, Integer> accountToPoliciesMap;
        public Map<Id, Integer> accountToEventsMap;
        public Map<Id, Integer> accountToTasksMap;

        /**
         * @description Constructor for PartnerStatistics
         */
        public PartnerStatistics() {
            this.partnerToAccountsMap = new Map<Id, List<Account>>();
            this.accountToPoliciesMap = new Map<Id, Integer>();
            this.accountToEventsMap = new Map<Id, Integer>();
            this.accountToTasksMap = new Map<Id, Integer>();
        }
    }

    /**
     * @description Builds all partner statistics maps
     * @param partnerIds Set of partner IDs to process
     * @return PartnerStatistics Object containing all the maps
     */
    public static PartnerStatistics buildPartnerStatistics(Set<Id> partnerIds) {
        PartnerStatistics stats = new PartnerStatistics();

        if (partnerIds == null || partnerIds.isEmpty()) {
            return stats;
        }

        stats.partnerToAccountsMap = buildPartnerToAccountsMap(partnerIds);
        Set<Id> accountIds = extractAccountIds(stats.partnerToAccountsMap);

        if (!accountIds.isEmpty()) {
            stats.accountToPoliciesMap = buildAccountToPoliciesMap(accountIds);
            stats.accountToEventsMap = buildAccountToEventsMap(accountIds);
            stats.accountToTasksMap = buildAccountToTasksMap(accountIds);
        }

        return stats;
    }

    /**
     * @description Builds partner to accounts mapping
     * @param partnerIds Set of partner IDs
     * @return Map<Id, List<Account>> Partner to accounts mapping
     */
    private static Map<Id, List<Account>> buildPartnerToAccountsMap(Set<Id> partnerIds) {
        Map<Id, List<Account>> partnerToAccountsMap = new Map<Id, List<Account>>();

        if (!Schema.sObjectType.Account.isAccessible()) {
            return partnerToAccountsMap;
        }

        List<Account> accounts = [SELECT Id, Partner__c FROM Account WHERE Partner__c IN :partnerIds];

        for (Account acc : accounts) {
            if (!partnerToAccountsMap.containsKey(acc.Partner__c)) {
                partnerToAccountsMap.put(acc.Partner__c, new List<Account>());
            }
            partnerToAccountsMap.get(acc.Partner__c).add(acc);
        }

        return partnerToAccountsMap;
    }

    /**
     * @description Extracts all account IDs from partner to accounts mapping
     * @param partnerToAccountsMap Partner to accounts mapping
     * @return Set<Id> Set of account IDs
     */
    private static Set<Id> extractAccountIds(Map<Id, List<Account>> partnerToAccountsMap) {
        Set<Id> accountIds = new Set<Id>();

        for (List<Account> accounts : partnerToAccountsMap.values()) {
            for (Account acc : accounts) {
                accountIds.add(acc.Id);
            }
        }

        return accountIds;
    }

    /**
     * @description Builds account to policies count mapping
     * @param accountIds Set of account IDs
     * @return Map<Id, Integer> Account to policies count mapping
     */
    private static Map<Id, Integer> buildAccountToPoliciesMap(Set<Id> accountIds) {
        Map<Id, Integer> accountToPoliciesMap = new Map<Id, Integer>();

        if (!Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
            return accountToPoliciesMap;
        }

        List<AggregateResult> policyCounts = [
            SELECT VRNA__Account__c accountId, COUNT(Id) policyCount
            FROM VRNA__Policy__c
            WHERE VRNA__Account__c IN :accountIds
            GROUP BY VRNA__Account__c
        ];

        for (AggregateResult ar : policyCounts) {
            Id accountId = (Id) ar.get('accountId');
            Integer count = (Integer) ar.get('policyCount');
            accountToPoliciesMap.put(accountId, count);
        }

        return accountToPoliciesMap;
    }

    /**
     * @description Builds account to events count mapping
     * @param accountIds Set of account IDs
     * @return Map<Id, Integer> Account to events count mapping
     */
    private static Map<Id, Integer> buildAccountToEventsMap(Set<Id> accountIds) {
        Map<Id, Integer> accountToEventsMap = new Map<Id, Integer>();

        if (!Schema.sObjectType.Event.isAccessible()) {
            return accountToEventsMap;
        }

        List<AggregateResult> eventCounts = [
            SELECT AccountId accountId, COUNT(Id) eventCount
            FROM Event
            WHERE AccountId IN :accountIds
            GROUP BY AccountId
        ];

        for (AggregateResult ar : eventCounts) {
            Id accountId = (Id) ar.get('accountId');
            Integer count = (Integer) ar.get('eventCount');
            accountToEventsMap.put(accountId, count);
        }

        return accountToEventsMap;
    }

    /**
     * @description Builds account to tasks count mapping
     * @param accountIds Set of account IDs
     * @return Map<Id, Integer> Account to tasks count mapping
     */
    private static Map<Id, Integer> buildAccountToTasksMap(Set<Id> accountIds) {
        Map<Id, Integer> accountToTasksMap = new Map<Id, Integer>();

        if (!Schema.sObjectType.Task.isAccessible()) {
            return accountToTasksMap;
        }

        List<AggregateResult> taskCounts = [
            SELECT WhatId accountId, COUNT(Id) taskCount
            FROM Task
            WHERE WhatId IN :accountIds
            GROUP BY WhatId
        ];

        for (AggregateResult ar : taskCounts) {
            Id accountId = (Id) ar.get('accountId');
            Integer count = (Integer) ar.get('taskCount');
            accountToTasksMap.put(accountId, count);
        }

        return accountToTasksMap;
    }

    /**
     * @description Updates partner with calculated statistics
     * @param partner Partner record to update
     * @param stats PartnerStatistics object containing all the maps
     * @return Partner__c Updated partner record
     */
    public static Partner__c updatePartnerWithStatistics(Partner__c partner, PartnerStatistics stats) {
        List<Account> accounts = stats.partnerToAccountsMap.get(partner.Id);
        if (accounts == null) {
            accounts = new List<Account>();
        }

        partner.Total_Accounts_Referred__c = accounts.size();
        partner.Total_Referred_Policies_Bound__c = calculateTotalPolicies(accounts, stats.accountToPoliciesMap);
        partner.Total_Activities_Done__c = calculateTotalActivities(
            accounts,
            stats.accountToEventsMap,
            stats.accountToTasksMap
        );

        return partner;
    }

    /**
     * @description Calculates total policies for accounts
     * @param accounts List of accounts
     * @param accountToPoliciesMap Account to policies mapping
     * @return Integer Total policies count
     */
    private static Integer calculateTotalPolicies(List<Account> accounts, Map<Id, Integer> accountToPoliciesMap) {
        Integer totalPolicies = 0;

        for (Account acc : accounts) {
            Integer policiesCount = accountToPoliciesMap.get(acc.Id);
            if (policiesCount != null) {
                totalPolicies += policiesCount;
            }
        }

        return totalPolicies;
    }

    /**
     * @description Calculates total activities (events + tasks) for accounts
     * @param accounts List of accounts
     * @param accountToEventsMap Account to events mapping
     * @param accountToTasksMap Account to tasks mapping
     * @return Integer Total activities count
     */
    private static Integer calculateTotalActivities(
        List<Account> accounts,
        Map<Id, Integer> accountToEventsMap,
        Map<Id, Integer> accountToTasksMap
    ) {
        Integer totalEvents = 0;
        Integer totalTasks = 0;

        for (Account acc : accounts) {
            Integer eventsCount = accountToEventsMap.get(acc.Id);
            if (eventsCount != null) {
                totalEvents += eventsCount;
            }

            Integer tasksCount = accountToTasksMap.get(acc.Id);
            if (tasksCount != null) {
                totalTasks += tasksCount;
            }
        }

        return totalEvents + totalTasks;
    }
}
