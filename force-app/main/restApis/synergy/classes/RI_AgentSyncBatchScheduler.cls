@SuppressWarnings(
	'PMD.CognitiveComplexity, PMD.NcssMethodCount, PMD.ExcessiveParameterList, PMD.VariableNamingConventions, PMD.ApexSuggestUsingNamedCred'
)
public class RI_AgentSyncBatchScheduler implements Database.Batchable<SObject>, Database.AllowsCallouts, Schedulable {
	public Database.QueryLocator start(Database.BatchableContext bc) {
		return Database.getQueryLocator(
			[
				SELECT Id, National_Producer_Number__c
				FROM Account
				WHERE
					RecordType.DeveloperName = 'Employee'
					AND National_Producer_Number__c != NULL
					AND VRNA__Active_Employee__c = TRUE
			]
		);
	}

	public void execute(Database.BatchableContext bc, List<Account> scope) {
		String token = 'Bearer ' + RI_SynergyHttpService.getToken();

		List<RI_AgentSyncEntityRequest> agentSyncEntityRequests = new List<RI_AgentSyncEntityRequest>();
		System.debug('agentSyncEntityRequests: ' + agentSyncEntityRequests);
		for (Account account : scope) {
			RI_AgentSyncEntityRequest agentSyncEntityRequest = new RI_AgentSyncEntityRequest();
			agentSyncEntityRequest.agentId = account.Id;
			agentSyncEntityRequest.npm = account.National_Producer_Number__c;
			agentSyncEntityRequests.add(agentSyncEntityRequest);
		}
		if (!agentSyncEntityRequests.isEmpty()) {
			sendAgentSyncRequest(JSON.serialize(agentSyncEntityRequests));
		}
	}

	@AuraEnabled
	public static void sendAgentSyncRequest(String jsonRequest) {
		System.System.debug('Request' + jsonRequest);

		if (jsonRequest == null || String.isEmpty(jsonRequest)) {
			return;
		}

		String token = 'Bearer ' + RI_SynergyHttpService.getToken();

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

	public void finish(Database.BatchableContext bc) {
		System.debug('RI_AgentSyncBatchScheduler Batch job finished.');
	}

	public void execute(SchedulableContext schedulableContext) {
		Database.executeBatch(this, 5);
	}
}
