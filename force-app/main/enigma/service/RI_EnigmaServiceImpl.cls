/**
 * @description       : This class is used to implement the RI_EnigmaService interface.
 * @author            : Tridev Rai
 * @group             : Enigma
 * @last modified on  : 07-18-2025
 **/
public with sharing class RI_EnigmaServiceImpl implements RI_EnigmaService{

    /**
     * @description Gets all rater enabled carriers for an agent.
     * @param agentId The agent ID.
     * @return List<RI_EnigmaRaterEnabledCarrier> List of rater enabled carriers.
     */
    public List<RI_EnigmaRaterEnabledCarrier> getRaterEnabledCarriers(Id agentId) {
        RI_CarrierAttributeFilter filter = new RI_CarrierAttributeFilter();
        filter.raterAvailable = 'true';
        return getCarriers(agentId, filter);
    }

    /**
     * @description Gets all rater enabled carriers for an agent with additional filtering options.
     * @param agentId The agent ID.
     * @param filter Additional filter criteria (optional).
     * @return List<RI_EnigmaRaterEnabledCarrier> List of rater enabled carriers.
     */
    public List<RI_EnigmaRaterEnabledCarrier> getCarriers(Id agentId, RI_CarrierAttributeFilter filter) {
        // Initialize filter if null
        filter = RI_EnigmaCarrierHelper.initializeFilterIfNull(filter);
        
        // Fetch carrier attributes and existing credentials
        List<Carrier_Attribute__c> carrierAttributes = RI_EnigmaCarrierHelper.fetchCarrierAttributes(filter);
        Set<String> existingAgentCredentialCarrierCodes = RI_EnigmaCarrierHelper.getExistingAgentCredentialCarrierCodes(agentId);
        
        // Group carriers by carrier code
        Map<String, List<Carrier_Attribute__c>> groupedCarriers = RI_EnigmaCarrierHelper.groupCarriersByCode(carrierAttributes);
        
        // Build result carriers
        return RI_EnigmaCarrierHelper.buildCarrierResults(groupedCarriers, existingAgentCredentialCarrierCodes);
    }

    /**
     * @description Gets credentials for an agent and carrier code.
     * @param agentId The agent ID.
     * @param carrierCode The carrier code.
     * @return List<RI_EnigmaCredentialPayload> List of credential payloads.
     */
    public List<RI_EnigmaCredentialPayload> getCredentials(Id agentId, String carrierCode) {
        List<RI_EnigmaCredentialPayload> result = new List<RI_EnigmaCredentialPayload>();
        
        // Get credentials using repository
        List<Agent_Carrier_Credential__c> credentials = RI_AgentCarrierCredentialRepo.getCredentialsByAgentAndCarrier(agentId, carrierCode);

        for (Agent_Carrier_Credential__c cred : credentials) {
            RI_EnigmaCredentialPayload payload = new RI_EnigmaCredentialPayload();
            payload.username = cred.Username__c;
            payload.subcode = cred.Sub_Code__c;
            payload.id = cred.Id;
            payload.agentId = cred.Agent__c;
            payload.carrierCode = cred.Carrier_Code__c;
            payload.carrierName = cred.Carrier_Name__c;

            if (String.isNotBlank(cred.State__c)) {
                List<String> states = cred.State__c.split(';');
                for (String state : states) {
                    payload.states.add(state.trim());
                }
            }
            if (String.isNotBlank(cred.Policy_Type__c)) {
                List<String> policyTypes = cred.Policy_Type__c.split(';');
                for (String policyType : policyTypes) {
                    payload.policyTypes.add(policyType.trim());
                }
            }

            result.add(payload);
        }

        return result;
    }

    /**
     * @description Gets dynamic labels for a carrier code.
     *              The Carrier_Credential_Management__mdt object is used to store the dynamic labels for a carrier.
     *              Per record may be applicable for multiple state and policy types.
     *              Therefore, the method returns a list of RI_EnigmaDynamicLabel objects.
     * @param carrierCode The carrier code.
     * @return List<RI_EnigmaDynamicLabel> Dynamic label information.
     */
    public List<RI_EnigmaDynamicLabel> getLabels(String carrierCode) {
        List<RI_EnigmaDynamicLabel> result = new List<RI_EnigmaDynamicLabel>();
        
        // Get carrier credential management metadata
        Map<String, Carrier_Credential_Management__mdt> carrierMetadata = Carrier_Credential_Management__mdt.getAll();
        for (Carrier_Credential_Management__mdt metadata : carrierMetadata.values()) {
            if (metadata.Carrier_Code__c == carrierCode) {
                RI_EnigmaDynamicLabel label = new RI_EnigmaDynamicLabel();
                label.subcodeLabel = metadata.SubCode_Label__c;
                label.subcodeTooltip = metadata.SubCode_Tooltip__c;
                label.usernameLabel = metadata.Username_Label__c;
                label.usernameTooltip = metadata.Username_Tooltip__c;
                label.passwordLabel = metadata.Password_Label__c;
                label.passwordTooltip = metadata.Password_Tooltip__c;
                label.states = metadata.Applicable_States__c.split(';');
                label.policyTypes = metadata.Applicable_Policy_Types__c.split(';');
                result.add(label);
            }
        }

        return result;
    }

    /**
     * @description Saves a credential payload.
     * @param payload The credential payload to save.
     */
    public void saveCredential(RI_EnigmaCredentialPayload payload) {
        if (payload == null) {
            Logger.error('RI_EnigmaServiceImpl.saveCredential: Payload cannot be null.');
            Logger.saveLog();
            throw new AuraHandledException('Payload cannot be null.');
        }
        RI_AgentCarrierCredentialRepo.createCredential(payload);
    }

    /**
     * @description Edits a credential payload.
     * @param payload The credential payload to edit.
     */
    public void editCredential(RI_EnigmaCredentialPayload payload) {
        if (payload == null) {
            Logger.error('RI_EnigmaServiceImpl.editCredential: Payload cannot be null.');
            Logger.saveLog();
            throw new AuraHandledException('Payload cannot be null.');
        }
        RI_AgentCarrierCredentialRepo.updateCredential(payload);
    }

    /**
     * @description Deletes a credential by record ID.
     * @param recordId The record ID to delete.
     */
    public void deleteCredential(String recordId) {
        RI_AgentCarrierCredentialRepo.deleteCredential(recordId);
    }

    /**
     * @description Gets credentials for third party integration.
     * @param requestPayload The request payload containing filter criteria.
     * @return RI_EnigmaResponsePayload List of encrypted credential payloads.
     */
    public RI_EnigmaResponsePayload getThirdPartyCredentials(RI_EnigmaRequestPayload requestPayload) {
        // Get stored credentials from repository
        List<Agent_Carrier_Credential__c> storedCredentials = RI_AgentCarrierCredentialRepo.getThirdPartyCredentials(requestPayload);
        // resulting credentials to be returned to the caller
        List<RI_EnigmaCredentialPayload> resultCredentials = new List<RI_EnigmaCredentialPayload>();
        
        for (Agent_Carrier_Credential__c storedCredential : storedCredentials) {
            // Create a new credential payload for the result
            RI_EnigmaCredentialPayload resultCredential = new RI_EnigmaCredentialPayload();
            resultCredential.username = storedCredential.Username__c;
            resultCredential.password = storedCredential.Password__c;
            resultCredential.subcode = storedCredential.Sub_Code__c;
            resultCredential.carrierCode = storedCredential.Carrier_Code__c;
            resultCredentials.add(resultCredential);
        }

        // Create a new response payload with the result credentials
        RI_EnigmaResponsePayload result = new RI_EnigmaResponsePayload();
        result.credentials = resultCredentials;
        return result;
    }
}