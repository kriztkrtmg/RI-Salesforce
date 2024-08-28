@SuppressWarnings('PMD.ExcessiveParameterList')
public without sharing class RI_RenewalFollowupTaskScheduler implements Schedulable {
	public void execute(SchedulableContext sc) {
		Date today = Date.today();
		List<VRNA__Policy__c> policiesToCheck = fetchRelevantPolicies(today);
		Set<Id> policiesWithOpenTasks = fetchPoliciesWithOpenTasks(policiesToCheck);

		// Filter the policiesToCheck to exclude those in policiesWithOpenTasks
		List<VRNA__Policy__c> filteredPolicies = new List<VRNA__Policy__c>();
		for (VRNA__Policy__c policy : policiesToCheck) {
			if (!policiesWithOpenTasks.contains(policy.Id)) {
				filteredPolicies.add(policy);
			}
		}

		Map<Id, Set<String>> whatIdToTypesMap = fetchTaskTypesByPolicyId(filteredPolicies);

		List<Task> tasksToCreate = new List<Task>();

		for (VRNA__Policy__c policy : filteredPolicies) {
			if (shouldSkipTaskCreation(policy, whatIdToTypesMap, today)) {
				continue;
			}

			Date dueDate = getNextWorkingDay(getDueDate(policy));

			tasksToCreate.add(createRenewalTask(policy, dueDate));
		}

		if (!tasksToCreate.isEmpty()) {
			insert tasksToCreate;
		}
	}

	private static List<VRNA__Policy__c> fetchRelevantPolicies(Date today) {
		Date clCheckDate = today.addDays(60);
		Date plCheckDate = today.addDays(30);

		return [
			SELECT
				Id,
				Name,
				VRNA__Expiration_Date__c,
				RecordType.Name,
				VRNA__Account_Manager__r.Name,
				VRNA__Policy_Number__c,
				VRNA__Cancellation_Date__c,
				VRNA__Policy_Type__c
			FROM VRNA__Policy__c
			WHERE
				VRNA__Expiration_Date__c IN :new List<Date>{ clCheckDate, plCheckDate }
				AND RecordType.Name IN ('Written PL', 'Written CL', 'Written Benefits')
				AND (VRNA__Cancellation_Date__c = NULL
				OR VRNA__Cancellation_Date__c > :today)
		];
	}

	private static Set<Id> fetchPoliciesWithOpenTasks(List<VRNA__Policy__c> policies) {
		Set<Id> policyIds = new Set<Id>();
		for (VRNA__Policy__c policy : policies) {
			policyIds.add(policy.Id);
		}

		return new Map<Id, AggregateResult>(
				[
					SELECT WhatId Id
					FROM Task
					WHERE WhatId IN :policyIds AND Status != 'Completed'
					GROUP BY WhatId
				]
			)
			.keySet();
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
			WHERE WhatId IN :policyIds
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

		if (
			(recordTypeName == 'Written CL' && daysToExpiration != 60) ||
			((recordTypeName == 'Written PL' || recordTypeName == 'Written Benefits') && daysToExpiration != 30)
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
				taskTypes.contains('Cancellation'))
			) {
				return true;
			}
		}

		return false;
	}

	private static Date getDueDate(VRNA__Policy__c policy) {
		String recordTypeName = policy.RecordType.Name;
		if (recordTypeName == 'Written PL' || recordTypeName == 'Written Benefits') {
			return policy.VRNA__Expiration_Date__c.addDays(30);
		} else if (recordTypeName == 'Written CL') {
			return policy.VRNA__Expiration_Date__c.addDays(60);
		}
		return null;
	}

	private static Date getNextWorkingDay(Date dateValue) {
		if (weekInitials(dateValue) == 'Sat') {
			return dateValue.addDays(2);
		} else if (weekInitials(dateValue) == 'Sun') {
			return dateValue.addDays(1);
		}
		return dateValue;
	}

	private static String weekInitials(Date dateValue) {
		Datetime tempDateTime = Datetime.newInstance(dateValue.year(), dateValue.month(), dateValue.day());
		String dayOfWeek = tempDateTime.format('EEE');
		return dayOfWeek;
	}

	private static Task createRenewalTask(VRNA__Policy__c policy, Date dueDate) {
		return new Task(
			WhatId = policy.Id,
			OwnerId = policy.VRNA__Account_Manager__c,
			Subject = 'Renewal Follow-up / ' +
				'LOB - ' +
				policy.VRNA__Policy_Type__c +
				' / ' +
				'Policy# - ' +
				policy.VRNA__Policy_Number__c +
				' / ' +
				'Expiration Date - ' +
				policy.VRNA__Expiration_Date__c.format(),
			ActivityDate = dueDate,
			Status = 'Not Started',
			Priority = 'Normal',
			Type = 'Renewal',
			Description = 'This is an automated renewal follow-up task. Could you reach out to the insured and get the policy renewed?'
		);
	}
}
