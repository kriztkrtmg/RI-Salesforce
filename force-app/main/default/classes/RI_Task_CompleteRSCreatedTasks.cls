public class RI_Task_CompleteRSCreatedTasks implements Database.Batchable<sObject> {
	public Database.QueryLocator start(Database.BatchableContext batchableContext) {
		String query = 'SELECT Id, Subject, Status, Email_Sent__c, Called_Insured__c FROM Task WHERE CreatedDate > 2024-02-14T00:00:00Z AND CreatedBy.Name = \'Renegade System\'';
		return Database.getQueryLocator(query);
	}

	public void execute(Database.BatchableContext batchableContext, List<Task> tasks) {
		List<Task> tasksToUpdate = new List<Task>();

		for (Task task : tasks) {
			if (task.Subject == 'Welcome Email & Call to Insured') {
				task.Email_Sent__c = 'No';
				task.Called_Insured__c = 'No';
			}
			task.Status = 'Completed';
			tasksToUpdate.add(task);
		}

		if (!tasksToUpdate.isEmpty()) {
			List<Database.SaveResult> updateResults = Database.update(tasksToUpdate, false);
			Logger.info('RI_Task_CompleteRSCreatedTasks Batch');
			Logger.info(JSON.serialize(updateResults));
			Logger.saveLog();
		}
	}

	public void finish(Database.BatchableContext batchableContext) {
		Logger.info('RI_Task_CompleteRSCreatedTasks Batch Completed');
		Logger.saveLog();
	}
}
