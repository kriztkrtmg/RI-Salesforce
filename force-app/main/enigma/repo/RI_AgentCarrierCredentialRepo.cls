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
        if (!Schema.sObjectType.Agent_Carrier_Credential__c.isAccessible()) {
            throw new AuraHandledException('You don\'t have permission to access Agent Carrier Credential records.');
        }
        List<Agent_Carrier_Credential__c> existingCredentials = [
            SELECT Id, Carrier_Code__c
            FROM Agent_Carrier_Credential__c
            WHERE Agent__c = :agentId AND Is_Deleted__c = FALSE
            LIMIT 500
        ];
        return existingCredentials;
    }

    /**
     * @description Gets credentials for an agent and carrier code.
     * @param agentId The agent ID.
     * @param carrierCode The carrier code.
     * @return List<Agent_Carrier_Credential__c> List of credentials.
     */
    public static List<Agent_Carrier_Credential__c> getCredentialsByAgentAndCarrier(Id agentId, String carrierCode) {
        if (!Schema.sObjectType.Agent_Carrier_Credential__c.isAccessible()) {
            throw new AuraHandledException('You don\'t have permission to access Agent Carrier Credential records.');
        }
        return [
            SELECT
                Id,
                Username__c,
                Password__c,
                State__c,
                Policy_Type__c,
                Sub_Code__c,
                Agent__c,
                Carrier_Code__c,
                Name_Of_Carrier__c,
                Is_Deleted__c,
                Is_Default__c
            FROM Agent_Carrier_Credential__c
            WHERE Agent__c = :agentId AND Carrier_Code__c = :carrierCode AND Is_Deleted__c = FALSE
        ];
    }

    /**
     * @description Gets credentials by record IDs.
     * @param recordIds The record IDs.
     * @return List<Agent_Carrier_Credential__c> List of credentials.
     */
    public static List<Agent_Carrier_Credential__c> getCredentialsByIds(List<String> recordIds) {
        if (!Schema.sObjectType.Agent_Carrier_Credential__c.isAccessible()) {
            throw new AuraHandledException('You don\'t have permission to access Agent Carrier Credential records.');
        }
        return [
            SELECT
                Id,
                Username__c,
                Password__c,
                Sub_Code__c,
                Agent__c,
                Carrier_Code__c,
                Name_Of_Carrier__c,
                Is_Deleted__c,
                State__c,
                Policy_Type__c,
                Is_Default__c
            FROM Agent_Carrier_Credential__c
            WHERE Id IN :recordIds AND Is_Deleted__c = FALSE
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

        List<Agent_Carrier_Credential__c> credentials = new List<Agent_Carrier_Credential__c>();

        credentials = Database.query(query);
        
        Boolean needDefault = false;
        
        if(!credentials.isEmpty()) {
            List<String> totalCarrierCodes = new List<String>(requestPayload.carrierCodes);
            
            for (Agent_Carrier_Credential__c credential : credentials) {
                Integer index = totalCarrierCodes.indexOf(credential.Carrier_Code__c);
                if (index != -1) {
                    totalCarrierCodes.remove(index);
                }
            }

            if (!totalCarrierCodes.isEmpty()) {
                // if there are carrier codes that are not in the credentials, we need to get the default credentials for them
                requestPayload.carrierCodes = totalCarrierCodes;
                needDefault = true;
            }
        }

        if (credentials.isEmpty() || needDefault) {
            String defaultQuery = RI_AgentCarrierCredentialQueryHelper.buildDefaultCredentialsQuery(requestPayload);
            credentials.addAll((List<Agent_Carrier_Credential__c>)Database.query(defaultQuery));
        }
        return credentials;
    }

    /**
     * @description Saves a credential.
     * @param credential The credential to save.
     * @return Agent_Carrier_Credential__c The saved credential.
     */
    public static Agent_Carrier_Credential__c saveCredential(Agent_Carrier_Credential__c credential) {
        if (!Schema.sObjectType.Agent_Carrier_Credential__c.isCreateable()) {
            throw new AuraHandledException('You don\'t have permission to create Agent Carrier Credential records.');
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
        return getCredentialsByIds(new List<String>{ credentialId })[0];
    }

    /**
     * @description Soft deletes a credential.
     * @param credential The credential to soft delete.
     */
    public static void softDeleteCredential(Agent_Carrier_Credential__c credential) {
        if (!Schema.sObjectType.Agent_Carrier_Credential__c.isUpdateable()) {
            throw new AuraHandledException('You don\'t have permission to update Agent Carrier Credential records.');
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
        if (!Schema.sObjectType.Agent_Carrier_Credential__c.isAccessible()) {
            throw new AuraHandledException('You don\'t have permission to access Agent Carrier Credential records.');
        }
        return [
                SELECT COUNT()
                FROM Agent_Carrier_Credential__c
                WHERE
                    Agent__c = :payload.agentId
                    AND Carrier_Code__c = :payload.carrierCode
                    AND Is_Deleted__c = FALSE
                    AND State__c IN :payload.states
                    AND Policy_Type__c IN :payload.policyTypes
            ] > 0;
    }

    /**
     * @description Checks if a default credential exists for a carrier.
     * @param agentId The agent ID.
     * @param carrierCode The carrier code.
     * @return Boolean True if a default credential exists for the carrier, false otherwise.
     */
    public static Boolean hasDefaultCredential(String agentId, String carrierCode) {
        if (!Schema.sObjectType.Agent_Carrier_Credential__c.isAccessible()) {
            throw new AuraHandledException('You don\'t have permission to access Agent Carrier Credential records.');
        }
        return [
            SELECT COUNT()
            FROM Agent_Carrier_Credential__c
            WHERE Agent__c = :agentId AND Carrier_Code__c = :carrierCode AND Is_Default__c = TRUE AND Is_Deleted__c = FALSE
        ] > 0;
    }
}
