/**
 * @class RI_AgentSyncBatchScheduler
 * @description Batch and Schedulable class that processes Employee Accounts with a valid National Producer Number
 *              and sends their information to the external Synergy agent sync API.
 * @author Binod Mishra
 * @created
 * @modificationHistory
 */
@SuppressWarnings(
    'PMD.CognitiveComplexity, PMD.NcssMethodCount, PMD.ExcessiveParameterList, PMD.VariableNamingConventions, PMD.ApexSuggestUsingNamedCred'
)
public class RI_AgentSyncBatchScheduler implements Database.Batchable<SObject>, Database.AllowsCallouts, Schedulable {
    /**
     * @method start
     * @description Prepares the scope of records for the batch job.
     * @param bc Database.BatchableContext
     * @return Database.QueryLocator to fetch Employee Accounts with NPN and active status.
     */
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

    /**
     * @method execute
     * @description Processes each batch scope and prepares a list of agent sync requests to send.
     * @param bc Database.BatchableContext
     * @param scope List of Account records
     */
    public void execute(Database.BatchableContext bc, List<Account> scope) {
        List<RI_AgentSyncEntityRequest> agentSyncEntityRequests = new List<RI_AgentSyncEntityRequest>();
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

    /**
     * @method sendAgentSyncRequest
     * @description Sends the agent sync data to the external Synergy API.
     * @param jsonRequest Serialized JSON string of agent sync data
     * @AuraEnabled This method can be called from Lightning components (if needed)
     */
    @AuraEnabled
    public static void sendAgentSyncRequest(String jsonRequest) {
        Logger.info('Request: ' + jsonRequest);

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
                Logger.info('Agent Sync Post succeeded: ' + response.getBody());
            } else {
                Logger.info('Agent Sync Post failed: ' + response.getStatus() + ' - ' + response.getBody());
            }
        } catch (Exception e) {
            Logger.info('Exception during Agent Sync API call: ' + e.getMessage());
        }
    }

    /**
     * @method finish
     * @description Runs after all batches are processed.
     * @param bc Database.BatchableContext
     */
    public void finish(Database.BatchableContext bc) {
        Logger.info('RI_AgentSyncBatchScheduler Batch job finished.');
        Logger.saveLog();
    }

    /**
     * @method execute
     * @description Method executed when the class is scheduled. Triggers batch execution with a scope size of 5.
     * @param schedulableContext SchedulableContext
     */
    public void execute(SchedulableContext schedulableContext) {
        Database.executeBatch(this, 5);
    }
}
