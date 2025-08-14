/**
 * @description Helper class to manage task type fetching and mapping logic for renewal follow-up tasks.
 *              Extracted from RI_RenewalFollowupTaskScheduler to reduce cyclomatic complexity.
 * @author Sumee
 */
public without sharing class RI_TaskTypeHelper {
    /**
     * Validates CRUD permissions for required objects
     * @description Checks if the current user has access to required objects
     * @return Boolean True if user has required permissions, false otherwise
     */
    public static Boolean validatePermissions() {
        if (!Schema.sObjectType.VRNA__Policy__c.isAccessible() || !Schema.sObjectType.Task.isAccessible()) {
            return false;
        }
        return true;
    }

    /**
     * Fetches task types by policy ID to determine if certain task types already exist.
     * Includes child policy tasks for package policies.
     * @param policies List of policies to check
     * @return Map of policy ID to set of task types
     * @description Fetches task types by policy ID to determine if certain task types already exist.
     */
    public static Map<Id, Set<String>> fetchTaskTypesByPolicyId(List<VRNA__Policy__c> policies) {
        // Validate CRUD permissions
        if (!validatePermissions()) {
            return new Map<Id, Set<String>>();
        }

        PolicyIdSets policySets = categorizePolicies(policies);
        Set<Id> childPolicyIds = fetchChildPolicyIds(policySets.packagePolicyIds);
        Map<Id, Set<String>> whatIdToTypesMap = buildTaskTypeMap(policySets.monolinePolicyIds, childPolicyIds);
        Map<Id, Set<String>> parentPolicyTaskMap = mapChildTasksToParents(childPolicyIds, whatIdToTypesMap);

        // Add parent policy tasks to the main map
        whatIdToTypesMap.putAll(parentPolicyTaskMap);

        return whatIdToTypesMap;
    }

    /**
     * @description Categorizes policies into package and monoline sets.
     * @param policies List of policies to categorize
     * @return PolicyIdSets containing categorized policy IDs
     */
    private static PolicyIdSets categorizePolicies(List<VRNA__Policy__c> policies) {
        Set<Id> packagePolicyIds = new Set<Id>();
        Set<Id> monolinePolicyIds = new Set<Id>();

        for (VRNA__Policy__c policy : policies) {
            if (policy.VRNA__Package_Type__c == 'Package Parent') {
                packagePolicyIds.add(policy.Id);
            } else if (policy.VRNA__Package_Type__c == 'Monoline') {
                monolinePolicyIds.add(policy.Id);
            }
        }

        return new PolicyIdSets(packagePolicyIds, monolinePolicyIds);
    }

    /**
     * @description Fetches child policy IDs for package policies.
     * @param packagePolicyIds Set of package policy IDs
     * @return Set of child policy IDs
     */
    private static Set<Id> fetchChildPolicyIds(Set<Id> packagePolicyIds) {
        return new Map<Id, AggregateResult>(
                [
                    SELECT Id
                    FROM VRNA__Policy__c
                    WHERE VRNA__LOBs_Parent_Policy__c IN :packagePolicyIds
                    GROUP BY Id
                ]
            )
            .keyset();
    }

    /**
     * @description Builds the task type map for monoline and child policies.
     * @param monolinePolicyIds Set of monoline policy IDs
     * @param childPolicyIds Set of child policy IDs
     * @return Map of policy ID to set of task types
     */
    private static Map<Id, Set<String>> buildTaskTypeMap(Set<Id> monolinePolicyIds, Set<Id> childPolicyIds) {
        Map<Id, Set<String>> whatIdToTypesMap = new Map<Id, Set<String>>();
        Set<Id> allPolicyIds = new Set<Id>();
        allPolicyIds.addAll(monolinePolicyIds);
        allPolicyIds.addAll(childPolicyIds);

        for (AggregateResult ar : [
            SELECT WhatId, Type
            FROM Task
            WHERE
                WhatId IN :allPolicyIds
                AND Status != 'Completed'
                AND Type IN (
                    'Renewal',
                    'Non Renewal',
                    'Non-Renewal',
                    'Cancellation',
                    'Save Cancellation',
                    'Payment Status Task',
                    'Billing',
                    'Finance Audit',
                    'Premium Audit'
                )
            GROUP BY WhatId, Type
        ]) {
            Id whatId = (Id) ar.get('WhatId');
            String type = (String) ar.get('Type');

            if (!whatIdToTypesMap.containsKey(whatId)) {
                whatIdToTypesMap.put(whatId, new Set<String>());
            }

            whatIdToTypesMap.get(whatId).add(type);
        }

        return whatIdToTypesMap;
    }

    /**
     * @description Maps child policy tasks back to parent policies.
     * @param childPolicyIds Set of child policy IDs
     * @param whatIdToTypesMap Map of policy ID to task types
     * @return Map of parent policy ID to set of task types
     */
    private static Map<Id, Set<String>> mapChildTasksToParents(
        Set<Id> childPolicyIds,
        Map<Id, Set<String>> whatIdToTypesMap
    ) {
        Map<Id, Set<String>> parentPolicyTaskMap = new Map<Id, Set<String>>();

        for (VRNA__Policy__c childPolicy : [
            SELECT Id, VRNA__LOBs_Parent_Policy__c
            FROM VRNA__Policy__c
            WHERE Id IN :childPolicyIds
        ]) {
            Set<String> childTaskTypes = whatIdToTypesMap.get(childPolicy.Id);
            if (childTaskTypes != null && !childTaskTypes.isEmpty()) {
                Id parentId = childPolicy.VRNA__LOBs_Parent_Policy__c;
                if (!parentPolicyTaskMap.containsKey(parentId)) {
                    parentPolicyTaskMap.put(parentId, new Set<String>());
                }
                parentPolicyTaskMap.get(parentId).addAll(childTaskTypes);
            }
        }

        return parentPolicyTaskMap;
    }

    /**
     * @description Inner class to hold categorized policy ID sets for package and monoline policies.
     * Used to organize policy IDs by their package type for efficient processing.
     */
    private class PolicyIdSets {
        /**
         * @description Set of package policy IDs
         */
        public Set<Id> packagePolicyIds;

        /**
         * @description Set of monoline policy IDs
         */
        public Set<Id> monolinePolicyIds;

        /**
         * @description Constructor for PolicyIdSets
         * @param packagePolicyIds Set of package policy IDs
         * @param monolinePolicyIds Set of monoline policy IDs
         */
        public PolicyIdSets(Set<Id> packagePolicyIds, Set<Id> monolinePolicyIds) {
            this.packagePolicyIds = packagePolicyIds;
            this.monolinePolicyIds = monolinePolicyIds;
        }
    }
}
