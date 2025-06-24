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
                VRNA__Department__c
            FROM VRNA__Policy__c
            WHERE
                VRNA__Expiration_Date__c IN :new List<Date>{ clCheckDate, plCheckDate, plHomeCheckDate }
                AND CCV_Policy__c = FALSE
                AND RecordType.Name IN ('Written PL', 'Written CL', 'Written Benefits')
                AND (VRNA__Cancellation_Date__c = NULL
                OR VRNA__Cancellation_Date__c > :today)
        ];
    }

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

    private static Boolean shouldSkipTaskCreation(
        VRNA__Policy__c policy,
        Map<Id, Set<String>> whatIdToTypesMap,
        Date today
    ) {
        Integer daysToExpiration = today.daysBetween(policy.VRNA__Expiration_Date__c);
        String recordTypeName = policy.RecordType.Name;
        String policyType = policy.VRNA__Policy_Type__c;

        if (
            (recordTypeName == 'Written CL' &&
            daysToExpiration != 60) ||
            (recordTypeName == 'Written Benefits' &&
            daysToExpiration != 30) ||
            (recordTypeName == 'Written PL' &&
            policyType != 'Homeowners' &&
            daysToExpiration != 30) ||
            (recordTypeName == 'Written PL' &&
            policyType == 'Homeowners' &&
            daysToExpiration != 45)
        ) {
            return true;
        }

        Set<String> taskTypes = whatIdToTypesMap.get(policy.Id);

        if (taskTypes != null) {
            if (
                recordTypeName == 'Written CL' && (taskTypes.contains('Non Renewal') || taskTypes.contains('Renewal'))
            ) {
                return true;
            }

            if (
                (recordTypeName == 'Written PL' || recordTypeName == 'Written Benefits') &&
                (taskTypes.contains('Non Renewal') ||
                taskTypes.contains('Renewal') ||
                taskTypes.contains('Cancellation') ||
                taskTypes.contains('Save Cancellation'))
            ) {
                return true;
            }
        }

        return false;
    }

    private static Date getDueDate(Date dateValue) {
        if (dateValue.toStartOfWeek().addDays(6) == dateValue) {
            return dateValue.addDays(2);
        } else if (dateValue.toStartOfWeek() == dateValue) {
            return dateValue.addDays(1);
        }
        return dateValue;
    }

    private static Task createRenewalTask(VRNA__Policy__c policy, Date dueDate) {
        Id taskOwnerId = policy.VRNA__Branch__c == 'Platform' &&
            policy.VRNA__Department__c == 'Commercial'
            ? policy.VRNA__Account_Manager__c
            : RENEWAL_QUEUE.Id;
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
