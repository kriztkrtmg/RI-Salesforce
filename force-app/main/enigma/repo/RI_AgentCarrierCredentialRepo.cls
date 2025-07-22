/**
 * @description       : This class is used to handle the AgentCarrierCredentialRepo.
 * @author            : Tridev Rai
 * @group             : Enigma
 * @last modified on  : 07-17-2025
 **/
public with sharing class RI_AgentCarrierCredentialRepo {

    /**
     * @description Gets List of existing credentials for an agent.
     * @param agentId The agent ID.
     * @return List<Agent_Carrier_Credential__c> List of existing credentials.
     */
    public static List<Agent_Carrier_Credential__c> getCredentialsByAgentId(Id agentId) {
        
        if (Agent_Carrier_Credential__c.SObjectType.getDescribe().isAccessible()) {
            List<Agent_Carrier_Credential__c> existingCredentials = [
                SELECT Id, Carrier_Code__c
                FROM Agent_Carrier_Credential__c 
                WHERE Agent__c = :agentId
                LIMIT 500
            ];
            return existingCredentials;
        }
        return null;
    }

    /**
     * @description Gets credentials for an agent and carrier code.
     * @param agentId The agent ID.
     * @param carrierCode The carrier code.
     * @return List<Agent_Carrier_Credential__c> List of credentials.
     */
    public static List<Agent_Carrier_Credential__c> getCredentialsByAgentAndCarrier(Id agentId, String carrierCode) {
        if (!Agent_Carrier_Credential__c.SObjectType.getDescribe().isAccessible()) {
            throw new AuraHandledException('You don\'t have permission to access Agent Carrier Credential records.');
        }

        return [
            SELECT Id, Username__c, Password__c, State__c, Policy_Type__c, Sub_Code__c, 
            Agent__c, Carrier_Code__c, Carrier_Name__c
            FROM Agent_Carrier_Credential__c 
            WHERE Agent__c = :agentId AND Carrier_Code__c = :carrierCode
        ];
    }

    /**
     * @description Gets credentials for third party integration with filters.
     * @param requestPayload The request payload containing filter criteria.
     * @return List<Agent_Carrier_Credential__c> List of credentials.
     */
    public static List<Agent_Carrier_Credential__c> getThirdPartyCredentials(RI_EnigmaRequestPayload requestPayload) {
        RI_AgentCarrierCredentialQueryHelper.validateAccess();
        
        String query = RI_AgentCarrierCredentialQueryHelper.buildCompleteQuery(requestPayload);
        
        return Database.query(query);
    }

    /**
     * @description Creates a new credential record.
     * @param payload The credential payload to save.
     * @return Agent_Carrier_Credential__c The created credential record.
     */
    public static Agent_Carrier_Credential__c createCredential(RI_EnigmaCredentialPayload payload) {
        if (!Agent_Carrier_Credential__c.SObjectType.getDescribe().isCreateable()) {
            Logger.error('RI_AgentCarrierCredentialRepo.createCredential: You don\'t have permission to create Agent Carrier Credential records.');
            Logger.saveLog();
            throw new AuraHandledException('You don\'t have permission to create Agent Carrier Credential records.');
        }

        Agent_Carrier_Credential__c credential = new Agent_Carrier_Credential__c();
        credential.Username__c = payload.username;
        credential.Password__c = RI_QuotingCredsHelper.encryptAndEncodePassword(payload.password);
        credential.Sub_Code__c = payload.subcode;
        credential.Agent__c = payload.agentId;
        credential.Carrier_Code__c = payload.carrierCode;

        if (payload.states != null && !payload.states.isEmpty()) {
            credential.State__c = String.join(payload.states, ';');
        }
        if (payload.policyTypes != null && !payload.policyTypes.isEmpty()) {
            credential.Policy_Type__c = String.join(payload.policyTypes, ';');
        }

        insert credential;
        return credential;
    }

    /**
     * @description Updates an existing credential record.
     * @param payload The credential payload to update.
     * @return Agent_Carrier_Credential__c The updated credential record.
     */
    public static Agent_Carrier_Credential__c updateCredential(RI_EnigmaCredentialPayload payload) {
        if (!Agent_Carrier_Credential__c.SObjectType.getDescribe().isUpdateable()) {
            throw new AuraHandledException('You don\'t have permission to update Agent Carrier Credential records.');
        }

        Agent_Carrier_Credential__c credential = new Agent_Carrier_Credential__c();
        credential.Id = payload.id;
        credential.Username__c = payload.username;
        credential.Password__c = RI_QuotingCredsHelper.encryptAndEncodePassword(payload.password);
        credential.Sub_Code__c = payload.subcode;
        
        if (payload.states != null && !payload.states.isEmpty()) {
            credential.State__c = String.join(payload.states, ';'); 
        }
        if (payload.policyTypes != null && !payload.policyTypes.isEmpty()) {
            credential.Policy_Type__c = String.join(payload.policyTypes, ';');
        }

        update credential;
        return credential;
    }

    /**
     * @description Deletes a credential by record ID.
     * @param recordId The record ID to delete.
     */
    public static void deleteCredential(String recordId) {
        if (!Agent_Carrier_Credential__c.SObjectType.getDescribe().isDeletable()) {
            throw new AuraHandledException('You don\'t have permission to delete Agent Carrier Credential records.');
        }

        Agent_Carrier_Credential__c credential = [SELECT Id FROM Agent_Carrier_Credential__c WHERE Id = :recordId];
        delete credential;
    }
}