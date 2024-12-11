@SuppressWarnings(
	'PMD.CognitiveComplexity, PMD.NcssMethodCount, PMD.ExcessiveParameterList, PMD.VariableNamingConventions, PMD.ApexSuggestUsingNamedCred'
)
public class RI_AgentSyncBatchScheduler implements Database.Batchable<SObject>, Database.AllowsCallouts, Schedulable {
	public Database.QueryLocator start(Database.BatchableContext BC) {
		return Database.getQueryLocator(
			[
				SELECT Id, National_Producer_Number__c
				FROM Account
				WHERE
					RecordType.DeveloperName = 'Employee'
					AND National_Producer_Number__c != NULL
					AND Id NOT IN (SELECT Employee_Account__c FROM NIPR_Carrier_Appointment__c)
					AND VRNA__Active_Employee__c = TRUE
			]
		);
	}

	public void execute(Database.BatchableContext BC, List<Account> scope) {
		String token = 'Bearer ' + RI_SynergyHttpService.getToken();

		List<RI_AgentSyncEntityRequest> agentSyncEntityRequests = new List<RI_AgentSyncEntityRequest>();
		System.debug('agentSyncEntityRequests: ' + agentSyncEntityRequests);
		for (Account account : scope) {
			RI_AgentSyncEntityRequest agentSyncEntityRequest = new RI_AgentSyncEntityRequest();
			agentSyncEntityRequest.agentId = account.Id;
			agentSyncEntityRequest.npm = account.National_Producer_Number__c;
			agentSyncEntityRequests.add(agentSyncEntityRequest);
		}

		String jsonRequest = JSON.serialize(agentSyncEntityRequests);

		Logger.info('Create agent sync request payload: ' + jsonRequest);

		Http http = new Http();
		HttpRequest request = new HttpRequest();

		Renegade_Org_Settings__c settings = Renegade_Org_Settings__c.getOrgDefaults();
		request.setEndpoint(settings.Renegade_Base_URL__c + '/synergy/api/v1/agent-sync/entity-info');
		request.setMethod('POST');
		request.setHeader('Content-Type', 'application/json');
		request.setHeader('Accept', '*/*');
		request.setBody(jsonRequest);
		request.setHeader('Authorization', token);

		try {
			HttpResponse response = http.send(request);
			if (response.getStatusCode() == 200) {
				System.debug('Agent Sync Post succeeded: ' + response.getBody());
				Logger.saveLog();
			} else {
				System.debug('Agent Sync Post failed: ' + response.getStatus() + ' - ' + response.getBody());
			}
		} catch (Exception e) {
			System.debug('Exception during Agent Sync  API call: ' + e.getMessage());
		}
	}

	public void finish(Database.BatchableContext BC) {
		System.debug('RI_AgentSyncBatchScheduler Batch job finished.');
	}

	public void execute(SchedulableContext schedulableContext) {
		Database.executeBatch(this);
	}
}
