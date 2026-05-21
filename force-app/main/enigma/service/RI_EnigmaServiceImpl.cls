/**
 * @description       : This class is used to implement the RI_EnigmaService interface.
 * @author            : Tridev Rai
 * @group             : Enigma
 * @last modified on  : 07-24-2025
 **/
public with sharing class RI_EnigmaServiceImpl implements RI_EnigmaService {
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
        Set<String> existingAgentCredentialCarrierCodes = RI_EnigmaCarrierHelper.getExistingAgentCredentialCarrierCodes(
            agentId
        );

        // Group carriers by carrier code
        Map<String, List<Carrier_Attribute__c>> groupedCarriers = RI_EnigmaCarrierHelper.groupCarriersByCode(
            carrierAttributes
        );

        // Build result carriers
        return RI_EnigmaCarrierHelper.buildCarrierResults(groupedCarriers, existingAgentCredentialCarrierCodes);
    }

    /**
     * @description Gets list of credentials for an agent and carrier code.
     * @param agentId The agent ID.
     * @param carrierCode The carrier code.
     * @return List<RI_EnigmaCredentialPayload> List of credential payloads.
     */
    public List<RI_EnigmaCredentialPayload> getCredentials(Id agentId, String carrierCode) {
        List<Agent_Carrier_Credential__c> credentials = RI_AgentCarrierCredentialRepo.getCredentialsByAgentAndCarrier(
            agentId,
            carrierCode
        );
        List<RI_EnigmaCredentialPayload> result = new List<RI_EnigmaCredentialPayload>();
        for (Agent_Carrier_Credential__c credential : credentials) {
            result.add(RI_EnigmaServiceHelper.buildCredentialPayload(credential));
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

        // Validate input parameter
        if (String.isBlank(carrierCode)) {
            Logger.warn('RI_EnigmaServiceImpl.getLabels: carrierCode is null or empty');
            throw new AuraHandledException('Carrier code is required');
        }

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
                label.isDefault = metadata.Is_Default__c;

                // Safely split states and policy types, handling null values
                if (String.isNotBlank(metadata.Applicable_States__c)) {
                    label.states = metadata.Applicable_States__c.split(';');
                } else {
                    label.states = new List<String>();
                }

                if (String.isNotBlank(metadata.Applicable_Policy_Types__c)) {
                    label.policyTypes = metadata.Applicable_Policy_Types__c.split(';');
                } else {
                    label.policyTypes = new List<String>();
                }

                result.add(label);
            }
        }

        return result;
    }

    /**
     * @description Saves a credential payload. For each (state, product) combination, soft deletes any existing record and inserts a new one.
     * @param payload The credential payload to save.
     * @throws AuraHandledException if required fields are missing or permissions are insufficient.
     */
    public void saveCredential(RI_EnigmaCredentialPayload payload) {
        RI_EnigmaServiceHelper.validateCredentialPayload(payload);

        // Encrypt once, gate on helix, then DML. Callout must precede DML in the same transaction.
        String encryptedPwd = RI_QuotingCredsHelper.encryptAndEncodePassword(payload.password);
        String portalUrl = resolvePortalUrl(payload);
        RI_HelixCredentialValidator.validate(payload.carrierCode, portalUrl, payload.username, encryptedPwd);

        Agent_Carrier_Credential__c credential = RI_EnigmaCredentialPayload.toAgentCarrierCredential(payload, encryptedPwd);
        RI_AgentCarrierCredentialRepo.saveCredential(credential);
    }

    /**
     * @description Edits a credential payload. Soft deletes old credential and saves new one.
     * @param payload The credential payload to edit.
     * @throws AuraHandledException if required fields are missing or permissions are insufficient.
     */
    public void editCredential(RI_EnigmaCredentialPayload payload) {
        RI_EnigmaServiceHelper.validateCredentialPayload(payload);

        // Encrypt once, gate on helix, then DML.
        String encryptedPwd = RI_QuotingCredsHelper.encryptAndEncodePassword(payload.password);
        String portalUrl = resolvePortalUrl(payload);
        RI_HelixCredentialValidator.validate(payload.carrierCode, portalUrl, payload.username, encryptedPwd);

        // Save new credential
        Agent_Carrier_Credential__c credential = RI_EnigmaCredentialPayload.toAgentCarrierCredential(payload, encryptedPwd);
        credential = RI_AgentCarrierCredentialRepo.saveCredential(credential);

        // Soft delete old credential
        Agent_Carrier_Credential__c oldCredential = RI_AgentCarrierCredentialRepo.getCredentialById(
            payload.recordIds[0]
        );
        RI_AgentCarrierCredentialRepo.softDeleteCredential(oldCredential);
    }

    /**
     * @description Deletes a credential by record ID (soft delete).
     * @param recordId The record ID to soft delete.
     * @throws AuraHandledException if recordId is null/empty or permissions are insufficient.
     * @throws AuraHandledException if the credential is default.
     */
    public void deleteCredential(String recordId) {
        if (String.isBlank(recordId)) {
            Logger.error('RI_EnigmaServiceImpl.deleteCredential: Record ID cannot be null or empty.');
            Logger.saveLog();
            throw new AuraHandledException('Record ID cannot be null or empty.');
        }

        // Check if user has permission to access Agent Carrier Credential records
        checkCredentialDmlPermissions();

        // Get credential to check if it is default
        Agent_Carrier_Credential__c credential = RI_AgentCarrierCredentialRepo.getCredentialById(recordId);

        // If default, throw error
        if (credential.Is_Default__c) {
            throw new AuraHandledException('You cannot delete a default credential.');
        }

        // Soft delete credential
        RI_AgentCarrierCredentialRepo.softDeleteCredential(credential);
    }

    /**
     * @description Deletes credentials for specific criteria using RI_EnigmaCredentialPayload.
     * @param payload The request payload containing filter criteria.
     * @throws AuraHandledException if required fields are missing or permissions are insufficient.
     */
    @SuppressWarnings('PMD.ApexCRUDViolation')
    public void deleteCredentials(RI_EnigmaCredentialPayload payload) {
        RI_EnigmaServiceHelper.validateCredentialPayload(payload);
        checkCredentialDmlPermissions();

        // Query records matching the criteria and soft delete them
        List<Agent_Carrier_Credential__c> recordsToDelete = [
            SELECT Id
            FROM Agent_Carrier_Credential__c
            WHERE
                Agent__c = :payload.agentId
                AND Carrier_Code__c = :payload.carrierCode
                AND State__c IN :payload.states
                AND Policy_Type__c IN :payload.policyTypes
                AND Is_Deleted__c = FALSE
        ];

        for (Agent_Carrier_Credential__c record : recordsToDelete) {
            record.Is_Deleted__c = true;
        }

        if (!recordsToDelete.isEmpty()) {
            update recordsToDelete;
        }
    }

    /**
     * @description Gets credentials for third party integration.
     * @param requestPayload The request payload containing filter criteria.
     * @return RI_EnigmaResponsePayload List of encrypted credential payloads.
     */
    public RI_EnigmaResponsePayload getThirdPartyCredentials(RI_EnigmaRequestPayload requestPayload) {
        // Get stored credentials from repository
        List<Agent_Carrier_Credential__c> storedCredentials = RI_AgentCarrierCredentialRepo.getThirdPartyCredentials(
            requestPayload
        );
        // Group credentials by username, password, and subcode
        Map<String, RI_EnigmaCredentialPayload> grouped = RI_EnigmaServiceHelper.groupCredentials(storedCredentials);

        // resulting credentials to be returned to the caller
        List<RI_EnigmaCredentialPayload> resultCredentials = new List<RI_EnigmaCredentialPayload>();

        for (RI_EnigmaCredentialPayload groupedCredential : grouped.values()) {
            // Create a new credential payload for the result
            RI_EnigmaCredentialPayload resultCredential = new RI_EnigmaCredentialPayload();
            resultCredential.username = groupedCredential.username;
            resultCredential.password = groupedCredential.password;
            resultCredential.subcode = groupedCredential.subcode;
            resultCredential.carrierCode = groupedCredential.carrierCode;
            resultCredentials.add(resultCredential);
        }

        // Create a new response payload with the result credentials
        RI_EnigmaResponsePayload result = new RI_EnigmaResponsePayload();
        result.credentials = resultCredentials;
        return result;
    }

    /**
     * @description Gets carrier codes that already have credentials based on the request payload filters.
     * @param requestQuery The request query containing filter criteria.
     * @return Set<String> Set of carrier codes that have existing credentials.
     */
    public Set<String> getCarrierCodesThatHaveCredentials(RI_EnigmaRequestPayload requestQuery) {
        List<Agent_Carrier_Credential__c> credentials = RI_AgentCarrierCredentialRepo.getThirdPartyCredentials(
            requestQuery
        );
        Set<String> carrierCodes = new Set<String>();
        for (Agent_Carrier_Credential__c credential : credentials) {
            carrierCodes.add(credential.Carrier_Code__c);
        }
        return carrierCodes;
    }

    /**
     * @description Checks if a credential exists for a state and LOB.
     * @param payload The credential payload to check.
     * @return Boolean True if a credential exists for the state and LOB, false otherwise.
     */
    @SuppressWarnings('PMD.ApexCRUDViolation')
    public Boolean credentialExistsForStateAndLob(RI_EnigmaCredentialPayload payload) {
        checkCredentialDmlPermissions();
        return RI_AgentCarrierCredentialRepo.credentialExistsForStateAndLob(payload);
    }

    /**
     * @description Checks if a default credential exists for the agent and its specific carrier.
     * @param agentId The agent ID.
     * @param carrierCode The carrier code of specific carrier.
     * @return Boolean True if a default credential exists for the carrier, false otherwise.
     */
    @SuppressWarnings('PMD.ApexCRUDViolation')
    public Boolean hasDefaultCredential(String agentId, String carrierCode) {
        checkCredentialDmlPermissions();
        return RI_AgentCarrierCredentialRepo.hasDefaultCredential(agentId, carrierCode);
    }

    /**
     * @description Checks if the running user has permission to perform DML on Agent_Carrier_Credential__c.
     * @throws AuraHandledException if permissions are insufficient.
     */
    private void checkCredentialDmlPermissions() {
        if (
            !Schema.sObjectType.Agent_Carrier_Credential__c.isAccessible() ||
            !Schema.sObjectType.Agent_Carrier_Credential__c.isUpdateable() ||
            !Schema.sObjectType.Agent_Carrier_Credential__c.isCreateable()
        ) {
            Logger.error(
                'RI_EnigmaServiceImpl.saveCredential: You don\'t have permission to access Agent Carrier Credential records.'
            );
            Logger.saveLog();
            throw new AuraHandledException('You don\'t have permission to access Agent Carrier Credential records.');
        }
    }

    private String resolvePortalUrl(RI_EnigmaCredentialPayload payload) {
        String state = (payload.states != null && !payload.states.isEmpty())
            ? payload.states[0]
            : null;
        String policyType = (payload.policyTypes != null && !payload.policyTypes.isEmpty())
            ? payload.policyTypes[0]
            : null;
        String url = RI_RatingMasterSelector.queryQuotingPortalUrl(payload.carrierCode, state, policyType);
        if (String.isBlank(url)) {
            String msg = 'No quoting portal URL is configured for ' + payload.carrierName +
                '. Please contact your administrator.';
            AuraHandledException ahe = new AuraHandledException(msg);
            ahe.setMessage(msg);
            throw ahe;
        }
        return url;
    }
}
