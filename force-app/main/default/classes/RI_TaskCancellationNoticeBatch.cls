public class RI_TaskCancellationNoticeBatch implements Database.Batchable<sObject> {
	public Database.QueryLocator start(Database.BatchableContext batchableContext) {
		String query =
			'SELECT Id, RecordTypeId ' +
			'FROM Task ' +
			'WHERE Subject LIKE \'%Cancellation Notice Received%\'';

		return Database.getQueryLocator(query);
	}

	public void execute(Database.BatchableContext batchableContext, List<Task> tasks) {
		Id recordTypeId = Schema.SObjectType.Task.getRecordTypeInfosByDeveloperName()
			.get('Cancellation_Notice_Task')
			.getRecordTypeId();

		if (recordTypeId != null) {
			List<Task> tasksToUpdate = new List<Task>();

			for (Task task : tasks) {
				task.RecordTypeId = recordTypeId;
				tasksToUpdate.add(task);
			}

			if (!tasksToUpdate.isEmpty()) {
				List<Database.SaveResult> updateResults = Database.update(tasksToUpdate, false);

				Logger.info('RI_TaskCancellationNoticeBatch Batch');
				Logger.info(JSON.serialize(updateResults));
				Logger.saveLog();
			}
		}
	}

	public void finish(Database.BatchableContext batchableContext) {
		Logger.info('RI_TaskCancellationNoticeBatch Batch completed');
		Logger.saveLog();
	}
}
