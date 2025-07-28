/**
 * @description Schedulable class that creates renewal follow-up tasks for policies approaching expiration.
 *              Checks for policies that are 30, 45, or 60 days from expiration based on their record type
 *              and creates tasks assigned to appropriate users based on branch assignment types.
 * @author Sumee
 */
@SuppressWarnings('PMD.ApexCRUDViolation')
public without sharing class RI_RenewalFollowupTaskScheduler implements Schedulable {
    private static final Group RENEWAL_QUEUE = [
        SELECT Id
        FROM Group
        WHERE Type = 'Queue' AND DeveloperName = 'Renewal_Queue'
    ];

    private static final Id RECORD_TYPE_ID = Schema.SObjectType.Task.getRecordTypeInfosByDeveloperName()
        .get('Renewal_FollowUp_Task')
        .getRecordTypeId();

    /**
     * @description Main execution method for the schedulable job.
     * Fetches relevant policies, checks for existing tasks, and creates renewal follow-up tasks.
     * @param sc The schedulable context
     */
    public void execute(SchedulableContext sc) {
        Date today = Date.today();
        List<VRNA__Policy__c> policiesToCheck = fetchRelevantPolicies(today);
        Set<Id> policiesWithOpenTasks = fetchPoliciesWithOpenTasks(policiesToCheck);
        Map<Id, Set<String>> whatIdToTypesMap = fetchTaskTypesByPolicyId(policiesToCheck);
        List<Task> tasksToCreate = new List<Task>();

        for (VRNA__Policy__c policy : policiesToCheck) {
            if (policiesWithOpenTasks.contains(policy.Id) || shouldSkipTaskCreation(policy, whatIdToTypesMap, today)) {
                continue;
            }
            Date dueDate = getDueDate(today);
            tasksToCreate.add(createRenewalTask(policy, dueDate));
        }

        if (!tasksToCreate.isEmpty()) {
            insert tasksToCreate;
        }
    }

    /**
     * @description Fetches policies that are approaching expiration based on their record type and expiration date.
     * @param today The current date
     * @return List of policies that need renewal follow-up tasks
     */
    private static List<VRNA__Policy__c> fetchRelevantPolicies(Date today) {
        Date clCheckDate = today.addDays(60);
        Date plCheckDate = today.addDays(30);
        Date plHomeCheckDate = today.addDays(45);

        return [
            SELECT
                Id,
                Name,
                VRNA__Expiration_Date__c,
                RecordType.Name,
                VRNA__Account_Manager__c,
                VRNA__Account_Manager__r.Name,
                VRNA__Policy_Number__c,
                VRNA__Cancellation_Date__c,
                VRNA__Policy_Type__c,
                VRNA__Package_Type__c,
                VRNA__Branch__c,
                VRNA__Department__c,
                Related_Branch__c,
                Related_Branch__r.Assignment_Type__c,
                Customer_Service_Representative__c
            FROM VRNA__Policy__c
            WHERE
                VRNA__Expiration_Date__c IN :new List<Date>{ clCheckDate, plCheckDate, plHomeCheckDate }
                AND CCV_Policy__c = FALSE
                AND RecordType.Name IN ('Written PL', 'Written CL', 'Written Benefits')
                AND (VRNA__Cancellation_Date__c = NULL
                OR VRNA__Cancellation_Date__c > :today)
        ];
    }

    /**
     * @description Fetches policies that have open tasks to avoid creating duplicate tasks.
     * @param policies List of policies to check
     * @return Set of policy IDs that have open tasks
     */
    private static Set<Id> fetchPoliciesWithOpenTasks(List<VRNA__Policy__c> policies) {
        Set<Id> packagePolicyIds = new Set<Id>();
        Set<Id> monolinePolicyIds = new Set<Id>();

        for (VRNA__Policy__c policy : policies) {
            if (policy.VRNA__Package_Type__c == 'Package Parent') {
                packagePolicyIds.add(policy.Id);
            } else if (policy.VRNA__Package_Type__c == 'Monoline') {
                monolinePolicyIds.add(policy.Id);
            }
        }

        Set<Id> childPolicyIds = new Map<Id, AggregateResult>(
                [
                    SELECT Id
                    FROM VRNA__Policy__c
                    WHERE VRNA__LOBs_Parent_Policy__c IN :packagePolicyIds
                    GROUP BY Id
                ]
            )
            .keyset();

        Set<Id> childPoliciesWithOpenTasks = new Map<Id, AggregateResult>(
                [
                    SELECT WhatId Id
                    FROM Task
                    WHERE WhatId IN :childPolicyIds AND Status != 'Completed'
                    GROUP BY WhatId
                ]
            )
            .keySet();

        Set<Id> packagePoliciesWithOpenTasks = new Map<Id, AggregateResult>(
                [
                    SELECT WhatId Id
                    FROM Task
                    WHERE WhatId IN :packagePolicyIds AND Status != 'Completed'
                    GROUP BY WhatId
                ]
            )
            .keySet();

        Set<Id> parentPoliciesWithChildTasks = new Set<Id>();
        for (VRNA__Policy__c policy : [
            SELECT VRNA__LOBs_Parent_Policy__c
            FROM VRNA__Policy__c
            WHERE Id IN :childPoliciesWithOpenTasks
        ]) {
            parentPoliciesWithChildTasks.add(policy.VRNA__LOBs_Parent_Policy__c);
        }

        Set<Id> monolinePoliciesWithOpenTasks = new Map<Id, AggregateResult>(
                [
                    SELECT WhatId Id
                    FROM Task
                    WHERE WhatId IN :monolinePolicyIds AND Status != 'Completed'
                    GROUP BY WhatId
                ]
            )
            .keySet();

        Set<Id> policiesWithOpenTasks = new Set<Id>();
        policiesWithOpenTasks.addAll(monolinePoliciesWithOpenTasks);
        policiesWithOpenTasks.addAll(parentPoliciesWithChildTasks);
        policiesWithOpenTasks.addAll(packagePoliciesWithOpenTasks);

        return policiesWithOpenTasks;
    }

    /**
     * @description Fetches task types by policy ID to determine if certain task types already exist.
     * @param policies List of policies to check
     * @return Map of policy ID to set of task types
     */
    private static Map<Id, Set<String>> fetchTaskTypesByPolicyId(List<VRNA__Policy__c> policies) {
        Set<Id> policyIds = new Set<Id>();
        for (VRNA__Policy__c policy : policies) {
            policyIds.add(policy.Id);
        }

        Map<Id, Set<String>> whatIdToTypesMap = new Map<Id, Set<String>>();

        for (AggregateResult ar : [
            SELECT WhatId, Type
            FROM Task
            WHERE WhatId IN :policyIds AND Type IN ('Non Renewal', 'Renewal', 'Cancellation', 'Save Cancellation')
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
     * @description Determines if task creation should be skipped based on policy criteria and existing tasks.
     * @param policy The policy to check
     * @param whatIdToTypesMap Map of policy ID to task types
     * @param today The current date
     * @return True if task creation should be skipped, false otherwise
     */
    private static Boolean shouldSkipTaskCreation(
        VRNA__Policy__c policy,
        Map<Id, Set<String>> whatIdToTypesMap,
        Date today
    ) {
        if (shouldSkipBasedOnExpirationDate(policy, today)) {
            return true;
        }

        return shouldSkipBasedOnExistingTasks(policy, whatIdToTypesMap);
    }

    /**
     * @description Checks if task creation should be skipped based on expiration date criteria.
     * @param policy The policy to check
     * @param today The current date
     * @return True if task creation should be skipped based on expiration date
     */
    private static Boolean shouldSkipBasedOnExpirationDate(VRNA__Policy__c policy, Date today) {
        Integer daysToExpiration = today.daysBetween(policy.VRNA__Expiration_Date__c);
        String recordTypeName = policy.RecordType.Name;
        String policyType = policy.VRNA__Policy_Type__c;

        // Written CL policies should be checked at 60 days
        if (recordTypeName == 'Written CL') {
            return daysToExpiration != 60;
        }

        // Written Benefits policies should be checked at 30 days
        if (recordTypeName == 'Written Benefits') {
            return daysToExpiration != 30;
        }

        // Written PL policies have different criteria based on policy type
        if (recordTypeName == 'Written PL') {
            if (policyType == 'Homeowners') {
                return daysToExpiration != 45;
            }
            return daysToExpiration != 30;
        }

        return false;
    }

    /**
     * @description Checks if task creation should be skipped based on existing task types.
     * @param policy The policy to check
     * @param whatIdToTypesMap Map of policy ID to task types
     * @return True if task creation should be skipped based on existing tasks
     */
    private static Boolean shouldSkipBasedOnExistingTasks(
        VRNA__Policy__c policy,
        Map<Id, Set<String>> whatIdToTypesMap
    ) {
        Set<String> taskTypes = whatIdToTypesMap.get(policy.Id);
        if (taskTypes == null) {
            return false;
        }

        String recordTypeName = policy.RecordType.Name;

        // Written CL policies skip if Non Renewal or Renewal tasks exist
        if (recordTypeName == 'Written CL') {
            return hasConflictingTaskTypes(taskTypes, new Set<String>{ 'Non Renewal', 'Renewal' });
        }

        // Written PL and Written Benefits policies skip if certain task types exist
        if (recordTypeName == 'Written PL' || recordTypeName == 'Written Benefits') {
            return hasConflictingTaskTypes(
                taskTypes,
                new Set<String>{ 'Non Renewal', 'Renewal', 'Cancellation', 'Save Cancellation' }
            );
        }

        return false;
    }

    /**
     * @description Checks if task types contain any of the conflicting types.
     * @param taskTypes Set of existing task types
     * @param conflictingTypes Set of conflicting task types to check for
     * @return True if any conflicting task types exist
     */
    private static Boolean hasConflictingTaskTypes(Set<String> taskTypes, Set<String> conflictingTypes) {
        for (String taskType : taskTypes) {
            if (conflictingTypes.contains(taskType)) {
                return true;
            }
        }
        return false;
    }

    /**
     * @description Calculates the due date for the renewal task based on the current date.
     * @param dateValue The current date
     * @return The calculated due date
     */
    private static Date getDueDate(Date dateValue) {
        if (dateValue.toStartOfWeek().addDays(6) == dateValue) {
            return dateValue.addDays(2);
        } else if (dateValue.toStartOfWeek() == dateValue) {
            return dateValue.addDays(1);
        }
        return dateValue;
    }

    /**
     * @description Creates a renewal task for the given policy with appropriate assignment.
     * @param policy The policy to create the task for
     * @param dueDate The due date for the task
     * @return The created task record
     */
    private static Task createRenewalTask(VRNA__Policy__c policy, Date dueDate) {
        String assignmentType = policy.Related_Branch__r != null ? policy.Related_Branch__r.Assignment_Type__c : null;
        Id taskOwnerId;

        if (assignmentType == 'CSR') {
            taskOwnerId = policy.Customer_Service_Representative__c;
        } else if (assignmentType == 'Renewal Queue') {
            taskOwnerId = RENEWAL_QUEUE.Id;
        } else {
            // Default to Account Manager
            taskOwnerId = policy.VRNA__Account_Manager__c;
        }

        return new Task(
            WhatId = policy.Id,
            RecordTypeId = RECORD_TYPE_ID,
            OwnerId = taskOwnerId,
            Subject = 'Renewal Follow-up - ' +
                policy.VRNA__Policy_Type__c +
                ' - ' +
                policy.VRNA__Policy_Number__c +
                ' - ' +
                'Exp: ' +
                policy.VRNA__Expiration_Date__c.format(),
            ActivityDate = dueDate,
            Status = 'Not Started',
            Priority = 'High',
            Type = 'Renewal',
            Description = 'This is an automated renewal follow-up task. Could you please reach out to the insured and get the policy renewed?'
        );
    }
}
