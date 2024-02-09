@isTest
public class RI_TaskCancellationNoticeBatch_TEST {
	@isTest
	static void testTaskCancellationNoticeBatch() {
		User adminUser = RI_TestUtility.createAdminUser();

		System.runAs(adminUser) {
			// Create test data - Queue and Users
			Group queueGroup = new Group(Name = 'Compliance Team', Type = 'Queue');
			insert queueGroup;

			QueuesObject testQueue = new QueueSObject(QueueID = queueGroup.id, SobjectType = 'Task');
			insert testQueue;

			Task task1 = new Task();
			task1.Subject = 'Cancellation Notice Received';
			task1.OwnerId = queueGroup.Id;
			insert task1;

			Task task2 = new Task();
			task2.Subject = 'Compliance Audit Task';
			task2.OwnerId = queueGroup.Id;
			insert task2;

			Task task3 = new Task();
			task3.Subject = 'Cancellation Notice Received';
			task3.OwnerId = queueGroup.Id;
			insert task3;

			Task task4 = new Task();
			task4.Subject = 'Compliance Audit Task';
			task4.OwnerId = queueGroup.Id;
			insert task4;

			// Start the batch
			Test.startTest();
			RI_TaskCancellationNoticeBatch batch = new RI_TaskCancellationNoticeBatch();
			Database.executeBatch(batch);
			Test.stopTest();

			// Verify the results
			task1 = [SELECT RecordTypeId FROM Task WHERE id = :task1.Id];
			task2 = [SELECT RecordTypeId FROM Task WHERE id = :task2.Id];
			task3 = [SELECT RecordTypeId FROM Task WHERE id = :task3.Id];
			task4 = [SELECT RecordTypeId FROM Task WHERE id = :task4.Id];

			System.assertEquals(
				Schema.SObjectType.Task.getRecordTypeInfosByDeveloperName()
					.get('Cancellation_Notice_Task')
					.getRecordTypeId(),
				task1.RecordTypeId
			);
			System.assertNotEquals(
				Schema.SObjectType.Task.getRecordTypeInfosByDeveloperName()
					.get('Cancellation_Notice_Task')
					.getRecordTypeId(),
				task2.RecordTypeId
			);
			System.assertEquals(
				Schema.SObjectType.Task.getRecordTypeInfosByDeveloperName()
					.get('Cancellation_Notice_Task')
					.getRecordTypeId(),
				task3.RecordTypeId
			);
			System.assertNotEquals(
				Schema.SObjectType.Task.getRecordTypeInfosByDeveloperName()
					.get('Cancellation_Notice_Task')
					.getRecordTypeId(),
				task4.RecordTypeId
			);
		}
	}
}
