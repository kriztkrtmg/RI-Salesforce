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
        public Map<Id, Integer> partnerToEventsMap;
        public Map<Id, Integer> partnerToTasksMap;

        /**
         * @description Constructor for PartnerStatistics
         */
        public PartnerStatistics() {
            this.partnerToAccountsMap = new Map<Id, List<Account>>();
            this.accountToPoliciesMap = new Map<Id, Integer>();
            this.partnerToEventsMap = new Map<Id, Integer>();
            this.partnerToTasksMap = new Map<Id, Integer>();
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

        stats.partnerToEventsMap = buildPartnerToEventsMap(partnerIds);
        stats.partnerToTasksMap = buildPartnerToTasksMap(partnerIds);

        stats.partnerToAccountsMap = buildPartnerToAccountsMap(partnerIds);
        Set<Id> accountIds = extractAccountIds(stats.partnerToAccountsMap);

        if (!accountIds.isEmpty()) {
            stats.accountToPoliciesMap = buildAccountToPoliciesMap(accountIds);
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
            WHERE
                VRNA__Account__c IN :accountIds
                AND RecordType.Name LIKE 'Written%'
                AND (NOT RecordType.Name LIKE '%LOB')
                AND CCV_Policy__c = FALSE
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
     * @param partnerIds Set of partner IDs
     * @return Map<Id, Integer> Partner to events count mapping
     */
    private static Map<Id, Integer> buildPartnerToEventsMap(Set<Id> partnerIds) {
        Map<Id, Integer> partnerToEventsMap = new Map<Id, Integer>();

        if (!Schema.sObjectType.Event.isAccessible()) {
            return partnerToEventsMap;
        }

        List<AggregateResult> eventCounts = [
            SELECT WhatId partnerId, COUNT(Id) eventCount
            FROM Event
            WHERE WhatId IN :partnerIds
            GROUP BY WhatId
        ];

        for (AggregateResult ar : eventCounts) {
            Id partnerId = (Id) ar.get('partnerId');
            Integer count = (Integer) ar.get('eventCount');
            partnerToEventsMap.put(partnerId, count);
        }

        return partnerToEventsMap;
    }

    /**
     * @description Builds account to tasks count mapping
     * @param partnerIds Set of partner IDs
     * @return Map<Id, Integer> Partner to tasks count mapping
     */
    private static Map<Id, Integer> buildPartnerToTasksMap(Set<Id> partnerIds) {
        Map<Id, Integer> partnerToTasksMap = new Map<Id, Integer>();

        if (!Schema.sObjectType.Task.isAccessible()) {
            return partnerToTasksMap;
        }

        List<AggregateResult> taskCounts = [
            SELECT WhatId partnerId, COUNT(Id) taskCount
            FROM Task
            WHERE WhatId IN :partnerIds
            GROUP BY WhatId
        ];

        for (AggregateResult ar : taskCounts) {
            Id partnerId = (Id) ar.get('partnerId');
            Integer count = (Integer) ar.get('taskCount');
            partnerToTasksMap.put(partnerId, count);
        }

        return partnerToTasksMap;
    }

    /**
     * @description Updates partner with calculated statistics
     * @param partner Partner record to update
     * @param stats PartnerStatistics object containing all the maps
     * @param partnerId Partner ID
     * @return Partner__c Updated partner record
     */
    public static Partner__c updatePartnerWithStatistics(Partner__c partner, PartnerStatistics stats, Id partnerId) {
        List<Account> accounts = stats.partnerToAccountsMap.get(partner.Id);
        if (accounts == null) {
            accounts = new List<Account>();
        }

        partner.Total_Accounts_Referred__c = accounts.size();
        partner.Total_Referred_Policies_Bound__c = calculateTotalPolicies(accounts, stats.accountToPoliciesMap);
        partner.Total_Activities_Done__c = calculateTotalActivities(
            partnerId,
            stats.partnerToEventsMap,
            stats.partnerToTasksMap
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
     * @param partnerId Partner ID
     * @param partnerToEventsMap Partner to events mapping
     * @param partnerToTasksMap Partner to tasks mapping
     * @return Integer Total activities count
     */
    private static Integer calculateTotalActivities(
        Id partnerId,
        Map<Id, Integer> partnerToEventsMap,
        Map<Id, Integer> partnerToTasksMap
    ) {
        Integer eventsCount = partnerToEventsMap.get(partnerId);
        Integer tasksCount = partnerToTasksMap.get(partnerId);

        Integer totalActivities = 0;
        if (eventsCount != null) {
            totalActivities += eventsCount;
        }
        if (tasksCount != null) {
            totalActivities += tasksCount;
        }

        return totalActivities;
    }
}
