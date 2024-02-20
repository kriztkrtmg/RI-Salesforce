@isTest
public class RI_Task_CompleteRSCreatedTasks_TEST {
	@isTest
	static void testBatch() {
		User adminUser = RI_TestUtility.createAdminUser();
		adminUser.FirstName = 'Renegade';
		adminUser.LastName = 'System';
		update adminUser;

		System.runAs(adminUser) {
			// Create test data - Tasks
			Task task1 = new Task(
				Subject = 'Welcome Email & Call to Insured',
				Status = 'Not Started',
				ActivityDate = Date.today().addDays(1)
			);
			insert task1;

			Test.startTest();
			// Execute the batch
			RI_Task_CompleteRSCreatedTasks batchInstance = new RI_Task_CompleteRSCreatedTasks();
			Database.executeBatch(batchInstance);
			Test.stopTest();

			// Verify that tasks have been updated and deleted
			Task updatedTask = [
				SELECT Id, Status
				FROM Task
				WHERE CreatedDate > 2024-02-14T00:00:00Z AND CreatedBy.Name = 'Renegade System' AND Id = :task1.Id
			];
			System.assertEquals('Completed', updatedTask.Status, 'Status Updated to Completed');
		}
	}
}
