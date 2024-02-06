public class RI_Task_DeleteCSRTasks implements Database.Batchable<sObject> {
	public Database.QueryLocator start(Database.BatchableContext batchableContext) {
		String query = 'SELECT Id, Status FROM Task WHERE Owner.Name = \'CSR Queue\'';
		return Database.getQueryLocator(query);
	}

	public void execute(Database.BatchableContext batchableContext, List<Task> tasks) {
		List<Task> tasksToUpdate = new List<Task>();

		for (Task task : tasks) {
			task.Status = 'Completed';
			tasksToUpdate.add(task);
		}

		if (!tasksToUpdate.isEmpty()) {
			try {
				List<Database.SaveResult> updateResults = Database.update(tasksToUpdate, false);
				Logger.info(JSON.serialize(updateResults));
			} catch (Exception e) {
				Logger.info('Failed Updating the task.');
			}
			List<Database.DeleteResult> deleteResults = Database.delete(tasksToUpdate, false);
			Logger.info('RI_Task_DeleteCSRTasks Batch');
			Logger.info(JSON.serialize(deleteResults));
			Logger.saveLog();
		}
	}

	public void finish(Database.BatchableContext batchableContext) {
		Logger.info('RI_Task_DeleteCSRTasks Batch Completed');
		Logger.saveLog();
	}
}
