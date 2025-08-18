/**
 * @description       : This class is used to implement the RI_EnigmaService interface.
 * @author            : Tridev Rai
 * @group             : Enigma
 * @last modified on  : 07-24-2025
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
     * @description Gets consolidated credentials for an agent and carrier code.
     *              Groups by username, password, and subcode, and aggregates states and products.
     * @param agentId The agent ID.
     * @param carrierCode The carrier code.
     * @return List<RI_EnigmaCredentialPayload> List of grouped credential payloads.
     */
    public List<RI_EnigmaCredentialPayload> getCredentials(Id agentId, String carrierCode) {
        List<Agent_Carrier_Credential__c> credentials = RI_AgentCarrierCredentialRepo.getCredentialsByAgentAndCarrier(agentId, carrierCode);
        Map<String, RI_EnigmaCredentialPayload> grouped = RI_EnigmaServiceHelper.groupCredentials(credentials);
        return new List<RI_EnigmaCredentialPayload>(grouped.values());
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

        // Prepare records for save operation
        Map<String, List<Agent_Carrier_Credential__c>> preparedRecords = 
            RI_EnigmaServiceHelper.prepareCredentialSave(payload);

        checkCredentialDmlPermissions();

        // Execute DML operations
        RI_EnigmaServiceHelper.executeCredentialDml(
            preparedRecords.get('toInsert'),
            preparedRecords.get('toSoftDelete'),
            null // No updates for save operation
        );
    }

    /**
     * @description Saves multiple credential payloads efficiently by preparing all records first, then executing DML operations.
     * @param payloads List of credential payloads to save.
     * @throws AuraHandledException if any payload is invalid or permissions are insufficient.
     */
    public void saveMultiCredentials(List<RI_EnigmaCredentialPayload> payloads) {
        // Validate the payloads list
        if (payloads == null || payloads.isEmpty()) {
            Logger.error('RI_EnigmaServiceImpl.saveMultiCredentials: Payloads list cannot be null or empty.');
            Logger.saveLog();
            throw new AuraHandledException('Credential payloads list cannot be null or empty.');
        }

        // Validate each payload individually
        for (RI_EnigmaCredentialPayload payload : payloads) {
            if (payload == null) {
                Logger.error('RI_EnigmaServiceImpl.saveMultiCredentials: Individual payload cannot be null.');
                Logger.saveLog();
                throw new AuraHandledException('Individual credential payload cannot be null.');
            }
            // Validate each payload structure
            RI_EnigmaServiceHelper.validateCredentialPayload(payload);
        }

        // Prepare all records for save operation (efficiently)
        Map<String, List<Agent_Carrier_Credential__c>> preparedRecords = 
            RI_EnigmaServiceHelper.prepareMultiCredentialSave(payloads);

        checkCredentialDmlPermissions();

        // Execute DML operations in batch
        RI_EnigmaServiceHelper.executeCredentialDml(
            preparedRecords.get('toInsert'),
            preparedRecords.get('toSoftDelete'),
            null // No updates for save operation
        );
    }



    /**
     * @description Edits a credential payload. Updates, inserts, or soft deletes records as needed for each (state, product) combination.
     * @param payload The credential payload to edit.
     * @throws AuraHandledException if required fields are missing or permissions are insufficient.
     */
    public void editCredential(RI_EnigmaCredentialPayload payload) {
        RI_EnigmaServiceHelper.validateCredentialPayload(payload);
        if (payload.recordIds == null || payload.recordIds.isEmpty()) {
            Logger.error('RI_EnigmaServiceImpl.editCredential: Record IDs cannot be null or empty.');
            Logger.saveLog();
            throw new AuraHandledException('Record IDs cannot be null or empty.');
        }

        // Prepare records for edit operation
        Map<String, List<Agent_Carrier_Credential__c>> preparedRecords = 
            RI_EnigmaServiceHelper.prepareCredentialEdit(payload);

        checkCredentialDmlPermissions();

        // Execute DML operations using helper
        RI_EnigmaServiceHelper.executeCredentialDml(
            preparedRecords.get('toInsert'),
            preparedRecords.get('toSoftDelete'),
            preparedRecords.get('toUpdate')
        );
    }

    /**
     * @description Edits multiple credential payloads efficiently by preparing all records first, then executing DML operations.
     * @param payloads List of credential payloads to edit.
     * @throws AuraHandledException if any payload is invalid or permissions are insufficient.
     */
    public void editMultiCredentials(List<RI_EnigmaCredentialPayload> payloads) {
        // Validate the payloads list
        if (payloads == null || payloads.isEmpty()) {
            Logger.error('RI_EnigmaServiceImpl.editMultiCredentials: Payloads list cannot be null or empty.');
            Logger.saveLog();
            throw new AuraHandledException('Credential payloads list cannot be null or empty.');
        }

        // Validate each payload individually
        for (RI_EnigmaCredentialPayload payload : payloads) {
            if (payload == null) {
                Logger.error('RI_EnigmaServiceImpl.editMultiCredentials: Individual payload cannot be null.');
                Logger.saveLog();
                throw new AuraHandledException('Individual credential payload cannot be null.');
            }
            // Validate each payload structure
            RI_EnigmaServiceHelper.validateCredentialPayload(payload);
            if (payload.recordIds == null || payload.recordIds.isEmpty()) {
                Logger.error('RI_EnigmaServiceImpl.editMultiCredentials: Record IDs cannot be null or empty for payload.');
                Logger.saveLog();
                throw new AuraHandledException('Record IDs cannot be null or empty for payload.');
            }
        }

        // Prepare all records for edit operation (efficiently)
        Map<String, List<Agent_Carrier_Credential__c>> preparedRecords = 
            RI_EnigmaServiceHelper.prepareMultiCredentialEdit(payloads);

        checkCredentialDmlPermissions();

        // Execute DML operations in batch
        RI_EnigmaServiceHelper.executeCredentialDml(
            preparedRecords.get('toInsert'),
            preparedRecords.get('toSoftDelete'),
            preparedRecords.get('toUpdate')
        );
    }

    /**
     * @description Deletes multiple credentials by record IDs (soft delete).
     * @param recordIds List of record IDs to soft delete.
     * @throws AuraHandledException if recordIds is null/empty or permissions are insufficient.
     */
    public void deleteCredentials(List<String> recordIds) {
        if (recordIds == null || recordIds.isEmpty()) {
            Logger.error('RI_EnigmaServiceImpl.deleteCredentials: Record IDs cannot be null or empty.');
            Logger.saveLog();
            throw new AuraHandledException('Record IDs cannot be null or empty.');
        }
        checkCredentialDmlPermissions();
        List<Agent_Carrier_Credential__c> recordsToDelete = RI_AgentCarrierCredentialRepo.getCredentialsByIds(recordIds);
        
        for (Agent_Carrier_Credential__c record : recordsToDelete) {
            record.Is_Deleted__c = true;
        }
        if (!recordsToDelete.isEmpty()) {
            update recordsToDelete;
        }
    }

    /**
     * @description Deletes credentials for specific criteria using RI_EnigmaRequestPayload.
     * @param payload The request payload containing filter criteria.
     * @throws AuraHandledException if required fields are missing or permissions are insufficient.
     */
    public void deleteCredentials(RI_EnigmaCredentialPayload payload) {
        RI_EnigmaServiceHelper.validateCredentialPayload(payload);
        checkCredentialDmlPermissions();

        // Query records matching the criteria and soft delete them
        List<Agent_Carrier_Credential__c> recordsToDelete = [
            SELECT Id 
            FROM Agent_Carrier_Credential__c 
            WHERE Agent__c = :payload.agentId 
            AND Carrier_Code__c = :payload.carrierCode
            AND State__c IN :payload.states 
            AND Policy_Type__c IN :payload.policyTypes
            AND Is_Deleted__c = false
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
        List<Agent_Carrier_Credential__c> storedCredentials = RI_AgentCarrierCredentialRepo.getThirdPartyCredentials(requestPayload);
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
        List<Agent_Carrier_Credential__c> credentials = RI_AgentCarrierCredentialRepo.getThirdPartyCredentials(requestQuery);
        Set<String> carrierCodes = new Set<String>();
        for (Agent_Carrier_Credential__c credential : credentials) {
            carrierCodes.add(credential.Carrier_Code__c);
        }
        return carrierCodes;
    }

    /**
     * @description Checks if the running user has permission to perform DML on Agent_Carrier_Credential__c.
     * @throws AuraHandledException if permissions are insufficient.
     */
    private void checkCredentialDmlPermissions() {
        Schema.DescribeSObjectResult describeResult = Agent_Carrier_Credential__c.SObjectType.getDescribe();
        if (!describeResult.isAccessible()) {
            Logger.error('RI_EnigmaServiceImpl.saveCredential: You don\'t have permission to access Agent Carrier Credential records.');
            Logger.saveLog();
            throw new AuraHandledException('You don\'t have permission to access Agent Carrier Credential records.');
        }
        if (!describeResult.isUpdateable()) {
            Logger.error('RI_EnigmaServiceImpl.saveCredential: You don\'t have permission to update Agent Carrier Credential records.');
            Logger.saveLog();
            throw new AuraHandledException('You don\'t have permission to update Agent Carrier Credential records.');
        }
        if (!describeResult.isCreateable()) {
            Logger.error('RI_EnigmaServiceImpl.saveCredential: You don\'t have permission to create Agent Carrier Credential records.');
            Logger.saveLog();
            throw new AuraHandledException('You don\'t have permission to create Agent Carrier Credential records.');
        }
    }
}