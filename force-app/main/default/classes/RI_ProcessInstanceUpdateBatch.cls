@SuppressWarnings('PMD.ExcessiveParameterList')
public class RI_ProcessInstanceUpdateBatch implements Database.Batchable<SObject> {
	private DateTime createdDate;
	private String action;
	private String comment;
	private List<String> ignoreProcessInstanceIds;

	public RI_ProcessInstanceUpdateBatch(
		DateTime createdDate,
		String action,
		String comment,
		List<String> ignoreProcessInstanceIds
	) {
		this.createdDate = createdDate;
		this.action = action;
		this.comment = comment;
		this.ignoreProcessInstanceIds = ignoreProcessInstanceIds;
	}

	public Database.QueryLocator start(Database.BatchableContext batchableContext) {
		DateTime endDate = createdDate.addDays(1);

		String query =
			'SELECT Id, ProcessInstanceId ' +
			'FROM ProcessInstanceWorkitem ' +
			'WHERE ProcessInstance.CreatedBy.Name LIKE \'%Renegade System%\' AND ' +
			'ProcessInstance.Status = \'Pending\' AND ' +
			'ProcessInstance.CreatedDate >= :createdDate AND ' +
			'ProcessInstance.CreatedDate < :endDate AND ' +
			'ProcessInstance.Id NOT IN :ignoreProcessInstanceIds';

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
