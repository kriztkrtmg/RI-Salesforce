@isTest
private class RI_RenewalFollowupTaskScheduler_TEST {
	//private static User adminUser = RI_TestUtility.createAdminUser();
	@testSetup
	static void setupTestData() {
		Date td = Date.today();
		User adminUser = RI_TestUtility.createAdminUser();
		adminUser.VRNA__Account_Manager__c = true;
		update adminUser;
		// Create test policies
		System.runAs(adminUser) {
			Account testAccountPL = RI_TestUtility.createAccount('Renegade Test Account PL');
			insert testAccountPL;

			Account testAccountCL = RI_TestUtility.createAccountCL('Renegade Test Account CL');
			insert testAccountCL;

			VRNA__Policy__c writtenPLPolicy = RI_TestUtility.createPolicyWithRecordType(
				testAccountPL.Id,
				RI_PolicyHelper.PL_TO_RTID.get(RI_PolicyHelper.WRITTEN_PL),
				td,
				td.addDays(45)
			);
			writtenPLPolicy.VRNA__Status__c = null;
			writtenPLPolicy.VRNA__Account_Manager__c = adminUser.Id;
			writtenPLPolicy.VRNA__Package_Type__c = 'Monoline';
			insert writtenPLPolicy;

			VRNA__Policy__c writtenCLPolicy = RI_TestUtility.createPolicyWithRecordType(
				testAccountCL.Id,
				RI_PolicyHelper.PL_TO_RTID.get(RI_PolicyHelper.WRITTEN_COMMERCIAL),
				td,
				td.addDays(60)
			);
			writtenCLPolicy.VRNA__Status__c = null;
			writtenCLPolicy.VRNA__Policy_Type__c = 'Accident';
			writtenCLPolicy.VRNA__Account_Manager__c = adminUser.Id;
			writtenCLPolicy.VRNA__Package_Type__c = 'Monoline';
			insert writtenCLPolicy;

			VRNA__Policy__c writtenBenefitsPolicy = RI_TestUtility.createPolicyWithRecordType(
				testAccountPL.Id,
				RI_PolicyHelper.PL_TO_RTID.get(RI_PolicyHelper.WRITTEN_BENIFITS),
				td,
				td.addDays(30)
			);
			writtenBenefitsPolicy.VRNA__Policy_Type__c = 'Life';
			writtenBenefitsPolicy.VRNA__Account_Manager__c = adminUser.Id;
			writtenBenefitsPolicy.VRNA__Package_Type__c = 'Monoline';
			insert writtenBenefitsPolicy;

			// Create open tasks for one of the policies
			Task openTask = new Task(
				WhatId = writtenBenefitsPolicy.Id,
				OwnerId = adminUser.Id,
				Status = 'Not Started',
				Priority = 'Normal',
				Subject = 'Test Task'
			);
			insert openTask;
		}
	}

	@isTest
	static void testSkipTaskCreationForPoliciesWithOpenTasks() {
		// Run the method
		DateTime futureDate = DateTime.now().addDays(1);
        Integer year = futureDate.year();
        Integer month = futureDate.month();
        Integer day = futureDate.day();
		Test.startTest();
		String jobId = System.schedule(
			'Test RI_RenewalFollowupTaskScheduler Job',
			'0 0 0 ' + day + ' ' + month + ' ? ' + year,
			new RI_RenewalFollowupTaskScheduler()
		);
		Test.stopTest();

		// Verify tasks were created for policies without open tasks
		List<Task> tasks = [
			SELECT Id, WhatId, Status, Subject
			FROM Task
			WHERE Subject LIKE 'Renewal Follow-up%'
		];

		System.assertEquals(2, tasks.size(), 'There should be 2 renewal tasks created.');
	}

	@isTest
	static void testSkipTaskCreationForPoliciesWithExceptedTaskTypes() {
		User adminUser = [SELECT Id FROM User WHERE Profile.Name = 'System Administrator' LIMIT 1];
		VRNA__Policy__c writtenCLPolicy = [
			SELECT Id
			FROM VRNA__Policy__c
			WHERE VRNA__Account__r.Name = 'Renegade Test Account CL'
			LIMIT 1
		];
		VRNA__Policy__c writtenPLPolicy = [
			SELECT Id
			FROM VRNA__Policy__c
			WHERE VRNA__Account__r.Name = 'Renegade Test Account PL'
			LIMIT 1
		];

		delete writtenPLPolicy;

		Task openTask = new Task(
			WhatId = writtenCLPolicy.Id,
			OwnerId = adminUser.Id,
			Status = 'Completed',
			Priority = 'Normal',
			Subject = 'Test Task',
			Type = 'Cancellation'
		);
		insert openTask;
		// Run the method
		DateTime futureDate = DateTime.now().addDays(1);
        Integer year = futureDate.year();
        Integer month = futureDate.month();
        Integer day = futureDate.day();
		Test.startTest();
		String jobId = System.schedule(
			'Test RI_RenewalFollowupTaskScheduler Job',
			'0 0 0 ' + day + ' ' + month + ' ? ' + year,
			new RI_RenewalFollowupTaskScheduler()
		);
		Test.stopTest();

		List<Task> tasks = [
			SELECT Id, WhatId, Status, Subject
			FROM Task
			WHERE Subject LIKE 'Renewal Follow-up%'
		];
		System.assertEquals(1, tasks.size(), 'There should be 1 renewal task created.');
		System.assertEquals(
			writtenCLPolicy.Id,
			tasks[0].WhatId,
			'Created renewal task should be associated with correct Policy.'
		);
	}
}