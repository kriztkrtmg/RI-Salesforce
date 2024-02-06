@isTest
private class RI_Task_UpdateCSRTasks_TEST {
	@isTest
	static void testBatchProcessing() {
		// Create test data - Queue and Users
		User currentTestUser = [
			SELECT id
			FROM User
			WHERE id = :UserInfo.getUserId()
		];
		Group queueGroup = new Group(Name = 'CSR Queue', Type = 'Queue');
		insert queueGroup;

		System.runAs(currentTestUser) {
			QueuesObject testQueue = new QueueSObject(QueueID = queueGroup.id, SobjectType = 'Task');
			insert testQueue;
		}

		// Create test data - Tasks assigned to the queue
		Task task = new Task(
			Subject = 'Test Task ',
			Status = 'Not Started',
			ActivityDate = Date.today().addDays(1),
			OwnerId = queueGroup.Id
		);
		insert task;

		Test.startTest();
		// Execute the batch
		RI_Task_UpdateCSRTasks batchInstance = new RI_Task_UpdateCSRTasks();
		Database.executeBatch(batchInstance);
		Test.stopTest();

		// Verify that tasks have been updated and deleted
		Task updatedTask = [SELECT Id, Status FROM Task WHERE Owner.Name = 'CSR Queue' AND Id = :task.Id];
		System.assertEquals(updatedTask.Status, 'Completed', 'Status Updated to Completed');
	}
}
