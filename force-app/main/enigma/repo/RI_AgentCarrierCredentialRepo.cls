/**
 * @description       : This class is used to handle the AgentCarrierCredentialRepo.
 * @author            : Tridev Rai
 * @group             : Enigma
 * @last modified on  : 07-25-2025
 **/
public with sharing class RI_AgentCarrierCredentialRepo {

    /**
     * @description Gets List of existing credentials for an agent.
     * @param agentId The agent ID.
     * @return List<Agent_Carrier_Credential__c> List of existing credentials.
     */
    public static List<Agent_Carrier_Credential__c> getCredentialsByAgentId(Id agentId) {
        
        Schema.DescribeSObjectResult describeResult = Agent_Carrier_Credential__c.SObjectType.getDescribe();
        if (describeResult.isAccessible()) {
            List<Agent_Carrier_Credential__c> existingCredentials = [
                SELECT Id, Carrier_Code__c
                FROM Agent_Carrier_Credential__c 
                WHERE Agent__c = :agentId
                AND Is_Deleted__c = false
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
        Schema.DescribeSObjectResult describeResult = Agent_Carrier_Credential__c.SObjectType.getDescribe();
        if (!describeResult.isAccessible()) {
            throw new AuraHandledException('You don\'t have permission to access Agent Carrier Credential records.');
        }

        return [
            SELECT Id, Username__c, Password__c, State__c, Policy_Type__c, Sub_Code__c, 
            Agent__c, Carrier_Code__c, Name_Of_Carrier__c, Is_Deleted__c, Is_Default__c
            FROM Agent_Carrier_Credential__c 
            WHERE Agent__c = :agentId AND Carrier_Code__c = :carrierCode AND Is_Deleted__c = false
        ];
    }

    /**
     * @description Gets credentials by record IDs.
     * @param recordIds The record IDs.
     * @return List<Agent_Carrier_Credential__c> List of credentials.
     */
    public static List<Agent_Carrier_Credential__c> getCredentialsByIds(List<String> recordIds) {
        Schema.DescribeSObjectResult describeResult = Agent_Carrier_Credential__c.SObjectType.getDescribe();
        if (!describeResult.isAccessible()) {
            throw new AuraHandledException('You don\'t have permission to access Agent Carrier Credential records.');
        }

        return [
            SELECT Id, Username__c, Password__c, Sub_Code__c, Agent__c, Carrier_Code__c, Name_Of_Carrier__c, Is_Deleted__c, State__c, Policy_Type__c, Is_Default__c
            FROM Agent_Carrier_Credential__c 
            WHERE Id IN :recordIds AND Is_Deleted__c = false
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
     * @description Saves a credential.
     * @param credential The credential to save.
     * @return Agent_Carrier_Credential__c The saved credential.
     */
    public static Agent_Carrier_Credential__c saveCredential(Agent_Carrier_Credential__c credential) {
        Schema.DescribeSObjectResult describeResult = Agent_Carrier_Credential__c.SObjectType.getDescribe();
        if (!describeResult.isAccessible() || !describeResult.isCreateable()) {
            throw new AuraHandledException('You don\'t have permission to access Agent Carrier Credential records.');
        }
        insert credential;
        return credential;
    }

    /**
     * @description Gets a credential by id.
     * @param credentialId The credential id.
     * @return Agent_Carrier_Credential__c The credential.
     */
    public static Agent_Carrier_Credential__c getCredentialById(Id credentialId) {
        return getCredentialsByIds(new List<String>{credentialId})[0];
    }

    /**
     * @description Soft deletes a credential.
     * @param credential The credential to soft delete.
     * @return void
     */
    public static void softDeleteCredential(Agent_Carrier_Credential__c credential) {
        Schema.DescribeSObjectResult describeResult = Agent_Carrier_Credential__c.SObjectType.getDescribe();
        if (!describeResult.isAccessible() || !describeResult.isUpdateable()) {
            throw new AuraHandledException('You don\'t have permission to access Agent Carrier Credential records.');
        }
        credential.Is_Deleted__c = true;
        update credential;
    }

    /**
     * @description Checks if a credential exists for a state and LOB.
     * @param payload The credential payload to check.
     * @return Boolean True if a credential exists for the state and LOB, false otherwise.
     */
    public static Boolean credentialExistsForStateAndLob(RI_EnigmaCredentialPayload payload) {
        Schema.DescribeSObjectResult describeResult = Agent_Carrier_Credential__c.SObjectType.getDescribe();
        if (!describeResult.isAccessible()) {
            throw new AuraHandledException('You don\'t have permission to access Agent Carrier Credential records.');
        }
        
        return [
            SELECT COUNT()
            FROM Agent_Carrier_Credential__c
            WHERE Agent__c = :payload.agentId 
            AND Carrier_Code__c = :payload.carrierCode 
            AND Is_Deleted__c = false
            AND State__c IN :payload.states AND Policy_Type__c IN :payload.policyTypes
        ] > 0;
    }
}