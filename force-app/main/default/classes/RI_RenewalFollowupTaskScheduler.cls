/**
 * @description Schedulable class that creates renewal follow-up tasks for policies approaching expiration.
 *              Checks for policies that are 30, 45, or 60 days from expiration based on their record type
 *              and creates tasks assigned to appropriate users based on branch assignment types.
 *              Only blocks task creation if specific conflicting task types exist:
 *              - Renewal, Non-Renewal, Non Renewal (all policies)
 *              - Cancellation, Payment Status Task (excluding Commercial Lines and Trucking policies)
 *              Branches listed in EXCLUDED_BRANCHES are skipped entirely (e.g. HIG Advisors LLC per VRNA-11587).
 * @author Sumee
 */
public without sharing class RI_RenewalFollowupTaskScheduler implements Schedulable {
    private static final Id RECORD_TYPE_ID = Schema.SObjectType.Task.getRecordTypeInfosByDeveloperName()
        .get('Renewal_FollowUp_Task')
        .getRecordTypeId();

    @TestVisible
    private static final Set<String> EXCLUDED_BRANCHES = new Set<String>{ 'HIG Advisors LLC' };

    /**
     * Validates CRUD permissions for required objects
     * @description Checks if the current user has access to required objects
     * @return Boolean True if user has required permissions, false otherwise
     */
    public static Boolean validatePermissions() {
        if (
            !Schema.sObjectType.VRNA__Policy__c.isAccessible() ||
            !Schema.sObjectType.Task.isAccessible() ||
            !Schema.sObjectType.Task.isCreateable() ||
            !Schema.sObjectType.Group.isAccessible()
        ) {
            return false;
        }
        return true;
    }

    /**
     * Gets the renewal queue with proper CRUD checks
     * @description Retrieves the renewal queue with permission validation
     * @return Group The renewal queue or null if not accessible
     */
    private static Group getRenewalQueue() {
        if (!Schema.sObjectType.Group.isAccessible()) {
            return null;
        }

        List<Group> queues = [
            SELECT Id
            FROM Group
            WHERE Type = 'Queue' AND DeveloperName = 'Renewal_Queue'
            LIMIT 1
        ];

        return queues.isEmpty() ? null : queues[0];
    }

    /**
     * @description Main execution method for the schedulable job.
     * Fetches relevant policies, checks for existing tasks, and creates renewal follow-up tasks.
     * @param sc The schedulable context
     */
    public void execute(SchedulableContext sc) {
        // Validate CRUD permissions
        if (!validatePermissions()) {
            return;
        }

        Date today = Date.today();
        List<VRNA__Policy__c> policiesToCheck = fetchRelevantPolicies(today);
        Map<Id, Set<String>> whatIdToTypesMap = fetchTaskTypesByPolicyId(policiesToCheck);
        List<Task> tasksToCreate = new List<Task>();

        for (VRNA__Policy__c policy : policiesToCheck) {
            if (shouldSkipTaskCreation(policy, whatIdToTypesMap, today)) {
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
                AND VRNA__Branch__c NOT IN :EXCLUDED_BRANCHES
                AND (VRNA__Cancellation_Date__c = NULL
                OR VRNA__Cancellation_Date__c > :today)
        ];
    }

    /**
     * @description Fetches task types by policy ID to determine if certain task types already exist.
     * Includes child policy tasks for package policies.
     * @param policies List of policies to check
     * @return Map of policy ID to set of task types
     */
    private static Map<Id, Set<String>> fetchTaskTypesByPolicyId(List<VRNA__Policy__c> policies) {
        return RI_TaskTypeHelper.fetchTaskTypesByPolicyId(policies);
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

        // Always skip if Renewal or Non-Renewal tasks exist
        if (hasConflictingTaskTypes(taskTypes, new Set<String>{ 'Renewal', 'Non Renewal', 'Non-Renewal' })) {
            return true;
        }

        // For Cancellation and Payment Status Task, exclude Commercial Lines and Trucking
        Boolean isCommercialOrTrucking =
            policy.VRNA__Department__c == 'Commercial' ||
            policy.VRNA__Department__c == 'Trucking';

        if (!isCommercialOrTrucking) {
            // For non-Commercial/non-Trucking policies, skip if Cancellation or Payment Status Task exist
            if (
                hasConflictingTaskTypes(
                    taskTypes,
                    new Set<String>{
                        'Cancellation',
                        'Save Cancellation',
                        'Payment Status Task',
                        'Billing',
                        'Finance Audit',
                        'Premium Audit'
                    }
                )
            ) {
                return true;
            }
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
            Group renewalQueue = getRenewalQueue();
            taskOwnerId = renewalQueue != null ? renewalQueue.Id : policy.VRNA__Account_Manager__c;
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
