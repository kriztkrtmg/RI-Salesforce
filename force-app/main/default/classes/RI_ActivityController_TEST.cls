@isTest
public class RI_ActivityController_TEST {
	@testSetup
	static void setupTestData() {
		Account testAccount = RI_TestUtility.createAccount('Test Account');
		insert testAccount;

		Task testTask = RI_TestUtility.createTask(testAccount.Id);
		insert testTask;

		Event testEvent = RI_TestUtility.createEvent(testAccount.Id);
		insert testEvent;
	}

	@isTest
	static void testGetActivities() {
		Account testAccount = [SELECT Id FROM Account LIMIT 1];

		Test.startTest();
		Map<String, List<Object>> result = RI_ActivityController.getActivities(testAccount.Id);
		Test.stopTest();

		System.assertEquals(true, result != null, 'Result should not be null');
		System.assert(result.containsKey('Task'), 'Result should contain Task key');
		System.assert(result.containsKey('Event'), 'Result should contain Event key');
		System.assertEquals(1, result.get('Task').size(), 'Task list should contain one entry');
		System.assertEquals(1, result.get('Event').size(), 'Event list should contain one entry');
	}

	@isTest
	static void testGetActivitiesWithInvalidId() {
		Test.startTest();
		Map<String, List<Object>> result = RI_ActivityController.getActivities(null);
		Test.stopTest();

		System.assertEquals(new Map<String, List<Object>>(), result, 'Result should be empty for invalid ID');
	}
}
