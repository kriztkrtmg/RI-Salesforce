@SuppressWarnings('PMD.ExcessiveParameterList')
public class RI_ProcessInstanceUpdateBatch implements Database.Batchable<SObject> {
	private String action;
	private String comment;
	private List<Id> processInstanceIds;

	public RI_ProcessInstanceUpdateBatch(
		String action,
		String comment,
		List<Id> processInstanceIds
	) {
		this.action = action;
		this.comment = comment;
		this.processInstanceIds = processInstanceIds;
	}

	public Database.QueryLocator start(Database.BatchableContext batchableContext) {
		String query =
			'SELECT Id, ProcessInstanceId ' +
			'FROM ProcessInstanceWorkitem ' +
			'WHERE ProcessInstance.Status = \'Pending\' AND ' +
			'ProcessInstanceId IN :processInstanceIds ' +
			'LIMIT 500';

		return Database.getQueryLocator(query);
	}

	public void execute(Database.BatchableContext batchableContext, List<ProcessInstanceWorkitem> scope) {
		List<Approval.ProcessWorkitemRequest> requests = new List<Approval.ProcessWorkitemRequest>();
		for (ProcessInstanceWorkitem workitem : scope) {
			Approval.ProcessWorkitemRequest req = new Approval.ProcessWorkitemRequest();
			req.setComments(comment);
			req.setAction(action);
			req.setWorkitemId(workitem.Id);
			requests.add(req);
		}

		if (!requests.isEmpty()) {
			List<Approval.ProcessResult> results = Approval.process(requests);
			Logger.info('RI_ProcessInstanceUpdateBatch Batch');
			Logger.info(JSON.serialize(results));
			Logger.saveLog();
		}
	}

	public void finish(Database.BatchableContext batchableContext) {
		Logger.info('RI_ProcessInstanceUpdateBatch Batch completed');
		Logger.saveLog();
	}
}