public with sharing class RI_EmployeeAccountNIPRSync {
	@future(callout=true)
	public static void syncNIPR(Set<Id> accountIds) {
		if (!Schema.sObjectType.Account.isAccessible()) {
			return;
		}
		List<Account> accounts = [
			SELECT Id, National_Producer_Number__c, VRNA__Active_Employee__c, RecordTypeId
			FROM Account
			WHERE Id IN :accountIds
		];

		List<RI_AgentSyncEntityRequest> agentSyncEntityRequests = new List<RI_AgentSyncEntityRequest>();
		Id employeeRTId = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName()
			.get('Employee')
			.getRecordTypeId();

		for (Account account : accounts) {
			if (
				account.National_Producer_Number__c == null ||
				account.VRNA__Active_Employee__c == false ||
				account.RecordTypeId != employeeRTId
			) {
				continue;
			}

			RI_AgentSyncEntityRequest req = new RI_AgentSyncEntityRequest();
			req.agentId = account.Id;
			req.npm = account.National_Producer_Number__c;
			agentSyncEntityRequests.add(req);
		}

		if (!agentSyncEntityRequests.isEmpty()) {
			RI_AgentSyncBatchScheduler.sendAgentSyncRequest(JSON.serialize(agentSyncEntityRequests));
		}
	}
}
