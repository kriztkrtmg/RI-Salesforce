public class RI_Task_UpdateCSRTasks implements Database.Batchable<sObject> {
	public Database.QueryLocator start(Database.BatchableContext batchableContext) {
		String query = 'SELECT Id, Status FROM Task WHERE Owner.Name = \'CSR Queue\' AND Status = \'Not Started\'';
		return Database.getQueryLocator(query);
	}

	public void execute(Database.BatchableContext batchableContext, List<Task> tasks) {
		List<Task> tasksToUpdate = new List<Task>();

		for (Task task : tasks) {
			task.Status = 'Completed';
			tasksToUpdate.add(task);
		}

		if (!tasksToUpdate.isEmpty()) {
			List<Database.SaveResult> updateResults = Database.update(tasksToUpdate, false);
			Logger.info('RI_Task_UpdateCSRTasks Batch');
			Logger.info(JSON.serialize(updateResults));
			Logger.saveLog();
		}
	}

	public void finish(Database.BatchableContext batchableContext) {
		Logger.info('RI_Task_UpdateCSRTasks Batch Completed');
		Logger.saveLog();
	}
}
