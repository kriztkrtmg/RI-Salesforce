public class RI_ProcessInstanceStepRejectBatch implements Database.Batchable<SObject> {
	private DateTime createdDate;
	private String action;

	public RI_ProcessInstanceStepRejectBatch(DateTime createdDate, String action) {
		this.createdDate = createdDate;
		this.action = action;
	}

	public Database.QueryLocator start(Database.BatchableContext batchableContext) {
		DateTime endDate = createdDate.addDays(1);

		String query =
			'SELECT Id, ProcessInstanceId ' +
			'FROM ProcessInstanceWorkitem ' +
			'WHERE ProcessInstance.CreatedBy.Name LIKE \'%Renegade System%\' AND ' +
			'ProcessInstance.Status = \'Pending\' AND ' +
			'ProcessInstance.CreatedDate >= :createdDate AND ' +
			'ProcessInstance.CreatedDate < :endDate';

		return Database.getQueryLocator(query);
	}

	public void execute(Database.BatchableContext batchableContext, List<ProcessInstanceWorkitem> scope) {
		List<Approval.ProcessWorkitemRequest> requests = new List<Approval.ProcessWorkitemRequest>();
		for (ProcessInstanceWorkitem workitem : scope) {
			Approval.ProcessWorkitemRequest req = new Approval.ProcessWorkitemRequest();
			req.setComments('Removed by Renegade System.');
			req.setAction(action);
			req.setWorkitemId(workitem.Id);
			requests.add(req);
		}

		if (!requests.isEmpty()) {
			List<Approval.ProcessResult> results = Approval.process(requests);
			Logger.info('RI_ProcessInstanceStepRejectBatch Batch');
			Logger.info(JSON.serialize(results));
			Logger.saveLog();
		}
	}

	public void finish(Database.BatchableContext batchableContext) {
		Logger.info('RI_ProcessInstanceStepRejectBatch Batch completed');
		Logger.saveLog();
	}
}
