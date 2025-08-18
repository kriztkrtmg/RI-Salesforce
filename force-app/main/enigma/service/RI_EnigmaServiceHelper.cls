/**
 * @description       : Helper class for RI_EnigmaServiceImpl operations.
 *                      Contains utility methods for credential grouping and payload building.
 * @author            : Tridev Rai
 * @group             : Enigma
 * @last modified on  : 07-25-2025
 **/
public with sharing class RI_EnigmaServiceHelper {

    /**
     * @description Groups credentials by username, password, and subcode, and aggregates states, products, and record IDs.
     * @param credentials List of Agent_Carrier_Credential__c records.
     * @return Map<String, RI_EnigmaCredentialPayload> Grouped by unique key.
     */
    public static Map<String, RI_EnigmaCredentialPayload> groupCredentials(List<Agent_Carrier_Credential__c> credentials) {
        Map<String, RI_EnigmaCredentialPayload> grouped = new Map<String, RI_EnigmaCredentialPayload>();
        for (Agent_Carrier_Credential__c cred : credentials) {
            String groupKey = buildGroupKey(cred);
            if (!grouped.containsKey(groupKey)) {
                grouped.put(groupKey, buildCredentialPayload(cred));
            }
            RI_EnigmaCredentialPayload groupPayload = grouped.get(groupKey);
            if (!groupPayload.states.contains(cred.State__c)) {
                groupPayload.states.add(cred.State__c);
            }
            if (!groupPayload.policyTypes.contains(cred.Policy_Type__c)) {
                groupPayload.policyTypes.add(cred.Policy_Type__c);
            }
            groupPayload.recordIds.add(cred.Id);
        }
        return grouped;
    }

    /**
     * @description Builds a unique group key for a credential based on username, password, and subcode.
     * @param cred The Agent_Carrier_Credential__c record.
     * @return String The group key.
     */
    public static String buildGroupKey(Agent_Carrier_Credential__c cred) {
        return cred.Username__c + '|' + cred.Password__c + '|' + cred.Sub_Code__c;
    }

    /**
     * @description Builds a unique key for state and product combination.
     * @param state The state code.
     * @param product The product type.
     * @return String The state|product key.
     */
    public static String buildStateProductKey(String state, String product) {
        return state + '|' + product;
    }

    /**
     * @description Builds a set of state|product combo keys from lists of states and products.
     * @param states List of states.
     * @param products List of products.
     * @return Set<String> of state|product keys.
     */
    public static Set<String> buildComboSet(List<String> states, List<String> products) {
        Set<String> combos = new Set<String>();
        for (String state : states) {
            for (String product : products) {
                combos.add(buildStateProductKey(state, product));
            }
        }
        return combos;
    }

    /**
     * @description Builds a RI_EnigmaCredentialPayload from a credential for grouping.
     * @param cred The Agent_Carrier_Credential__c record.
     * @return RI_EnigmaCredentialPayload The initial payload for the group.
     */
    public static RI_EnigmaCredentialPayload buildCredentialPayload(Agent_Carrier_Credential__c cred) {
        RI_EnigmaCredentialPayload payload = new RI_EnigmaCredentialPayload();
        payload.username = cred.Username__c;
        payload.password = cred.Password__c;
        payload.subcode = cred.Sub_Code__c;
        payload.agentId = cred.Agent__c;
        payload.carrierCode = cred.Carrier_Code__c;
        payload.carrierName = cred.Name_Of_Carrier__c;
        payload.states = cred.Is_Default__c ? new List<String>{'All'} : new List<String>{cred.State__c};
        payload.policyTypes = cred.Is_Default__c ? new List<String>{'All'} : new List<String>{cred.Policy_Type__c};
        payload.recordIds = new List<String>{cred.Id};
        payload.isDefault = cred.Is_Default__c;
        return payload;
    }

        /**
     * @description Validates the credential payload for both save and edit operations.
     * @param payload The credential payload to validate.
     * @throws AuraHandledException if required fields are missing.
     */
    public static void validateCredentialPayload(RI_EnigmaCredentialPayload payload) {
        if (!isValidPayload(payload)) {
            Logger.error('RI_EnigmaServiceImpl: Payload or required fields cannot be null or empty.');
            Logger.saveLog();
            throw new AuraHandledException('Payload or required fields cannot be null or empty.');
        }
    }
    
    /**
     * @description Checks if the payload is valid by validating all required fields.
     * @param payload The credential payload to validate.
     * @return Boolean True if payload is valid, false otherwise.
     */
    private static Boolean isValidPayload(RI_EnigmaCredentialPayload payload) {
        if (payload == null || payload.agentId == null) {
            return false;
        }
        
        if (String.isBlank(payload.carrierCode) || String.isBlank(payload.username) || String.isBlank(payload.password)) {
            return false;
        }

        if (!payload.isDefault && (payload.states == null || payload.states.isEmpty() || payload.policyTypes == null || payload.policyTypes.isEmpty())) {
            return false;
        }
        
        return true;
    }

    /**
     * @description Builds a map of (state|product) to credential for quick lookup.
     * @param creds List of Agent_Carrier_Credential__c records.
     * @return Map<String, Agent_Carrier_Credential__c> keyed by state|product.
     */
    public static Map<String, Agent_Carrier_Credential__c> buildStateProductMap(List<Agent_Carrier_Credential__c> creds) {
        Map<String, Agent_Carrier_Credential__c> mapResult = new Map<String, Agent_Carrier_Credential__c>();
        for (Agent_Carrier_Credential__c cred : creds) {
            String key = RI_EnigmaServiceHelper.buildStateProductKey(cred.State__c, cred.Policy_Type__c);
            mapResult.put(key, cred);
        }
        return mapResult;
    }

     /**
     * @description Returns a set of state|product combo keys from a list of credentials.
     * @param records List of Agent_Carrier_Credential__c records.
     * @return Set<String> of state|product keys.
     */
    public static Set<String> getComboSetFromRecords(List<Agent_Carrier_Credential__c> records) {
        Set<String> combos = new Set<String>();
        for (Agent_Carrier_Credential__c record : records) {
            combos.add(RI_EnigmaServiceHelper.buildStateProductKey(record.State__c, record.Policy_Type__c));
        }
        return combos;
    }

    /**
     * @description Returns a list of credentials to update based on new combos and payload.
     * @param existingRecords List of Agent_Carrier_Credential__c records.
     * @param newCombos Set of new state|product combos.
     * @param payload The credential payload.
     * @return List<Agent_Carrier_Credential__c> to update.
     */
    public static List<Agent_Carrier_Credential__c> getCredentialsToUpdate(List<Agent_Carrier_Credential__c> existingRecords, Set<String> newCombos, RI_EnigmaCredentialPayload payload) {
        List<Agent_Carrier_Credential__c> toUpdate = new List<Agent_Carrier_Credential__c>();
        for (Agent_Carrier_Credential__c record : existingRecords) {
            String combo = RI_EnigmaServiceHelper.buildStateProductKey(record.State__c, record.Policy_Type__c);
            if (newCombos.contains(combo)) {
                if (updateCredentialFieldsIfChanged(record, payload)) {
                    toUpdate.add(record);
                }
            }
        }
        return toUpdate;
    }

    /**
     * @description Updates credential fields if they differ from the payload. Returns true if any field was changed.
     * @param record The credential record to update.
     * @param payload The credential payload with new values.
     * @return Boolean True if any field was changed, false otherwise.
     */
    private static Boolean updateCredentialFieldsIfChanged(Agent_Carrier_Credential__c record, RI_EnigmaCredentialPayload payload) {
        Boolean changed = false;
        if (record.Username__c != payload.username) {
            record.Username__c = payload.username;
            changed = true;
        }
        String encryptedPassword = RI_QuotingCredsHelper.encryptAndEncodePassword(payload.password);
        if (record.Password__c != encryptedPassword) {
            record.Password__c = encryptedPassword;
            changed = true;
        }
        if (record.Sub_Code__c != payload.subcode) {
            record.Sub_Code__c = payload.subcode;
            changed = true;
        }
        return changed;
    }

    /**
     * @description Returns a list of credentials to soft delete based on new combos.
     * @param existingRecords List of Agent_Carrier_Credential__c records.
     * @param newCombos Set of new state|product combos.
     * @return List<Agent_Carrier_Credential__c> to soft delete.
     */
    public static List<Agent_Carrier_Credential__c> getCredentialsToSoftDelete(List<Agent_Carrier_Credential__c> existingRecords, Set<String> newCombos) {
        List<Agent_Carrier_Credential__c> toSoftDelete = new List<Agent_Carrier_Credential__c>();
        for (Agent_Carrier_Credential__c record : existingRecords) {
            String combo = RI_EnigmaServiceHelper.buildStateProductKey(record.State__c, record.Policy_Type__c);
            if (!newCombos.contains(combo)) {
                record.Is_Deleted__c = true;
                toSoftDelete.add(record);
            }
        }
        return toSoftDelete;
    }

    /**
     * @description Returns a list of credentials to insert based on new combos and existing combos.
     * @param newCombos Set of new state|product combos.
     * @param existingCombos Set of existing state|product combos.
     * @param payload The credential payload.
     * @return List<Agent_Carrier_Credential__c> to insert.
     */
    public static List<Agent_Carrier_Credential__c> getCredentialsToInsert(Set<String> newCombos, Set<String> existingCombos, RI_EnigmaCredentialPayload payload) {
        List<Agent_Carrier_Credential__c> toInsert = new List<Agent_Carrier_Credential__c>();
        for (String combo : newCombos) {
            if (!existingCombos.contains(combo)) {
                String[] parts = combo.split('\\|');
                toInsert.add(RI_EnigmaCredentialPayload.toAgentCarrierCredential(payload, parts[0], parts[1]));
            }
        }
        return toInsert;
    }

    /**
     * @description Prepares credential records for save operation by determining what to insert and soft delete.
     * @param payload The credential payload to save.
     * @return Map<String, List<Agent_Carrier_Credential__c>> with keys 'toInsert' and 'toSoftDelete'.
     */
    public static Map<String, List<Agent_Carrier_Credential__c>> prepareCredentialSave(RI_EnigmaCredentialPayload payload) {
        List<Agent_Carrier_Credential__c> toInsert = new List<Agent_Carrier_Credential__c>();
        List<Agent_Carrier_Credential__c> toSoftDelete = new List<Agent_Carrier_Credential__c>();

        Map<String, Agent_Carrier_Credential__c> existingMap = buildStateProductMap(
            RI_AgentCarrierCredentialRepo.getCredentialsByAgentAndCarrier(payload.agentId, payload.carrierCode)
        );

        for (String state : payload.states) {
            for (String product : payload.policyTypes) {
                String key = buildStateProductKey(state, product);
                if (existingMap.containsKey(key)) {
                    Agent_Carrier_Credential__c cred = existingMap.get(key);
                    cred.Is_Deleted__c = true;
                    toSoftDelete.add(cred);
                }
                toInsert.add(RI_EnigmaCredentialPayload.toAgentCarrierCredential(payload, state, product));
            }
        }

        Map<String, List<Agent_Carrier_Credential__c>> result = new Map<String, List<Agent_Carrier_Credential__c>>();
        result.put('toInsert', toInsert);
        result.put('toSoftDelete', toSoftDelete);
        
        return result;
    }

    /**
     * @description Prepares credential records for multi-save operation by reusing prepareCredentialSave for each payload.
     * @param payloads List of credential payloads to save.
     * @return Map<String, List<Agent_Carrier_Credential__c>> with keys 'toInsert' and 'toSoftDelete'.
     */
    public static Map<String, List<Agent_Carrier_Credential__c>> prepareMultiCredentialSave(List<RI_EnigmaCredentialPayload> payloads) {
        List<Agent_Carrier_Credential__c> allToInsert = new List<Agent_Carrier_Credential__c>();
        List<Agent_Carrier_Credential__c> allToSoftDelete = new List<Agent_Carrier_Credential__c>();

        // Reuse existing prepareCredentialSave method for each payload
        for (RI_EnigmaCredentialPayload payload : payloads) {
            Map<String, List<Agent_Carrier_Credential__c>> preparedRecords = prepareCredentialSave(payload);
            allToInsert.addAll(preparedRecords.get('toInsert'));
            allToSoftDelete.addAll(preparedRecords.get('toSoftDelete'));
        }

        Map<String, List<Agent_Carrier_Credential__c>> result = new Map<String, List<Agent_Carrier_Credential__c>>();
        result.put('toInsert', allToInsert);
        result.put('toSoftDelete', allToSoftDelete);
        
        return result;
    }

    /**
     * @description Prepares credential records for edit operation by determining what to insert, update, and soft delete.
     * @param payload The credential payload to edit.
     * @return Map<String, List<Agent_Carrier_Credential__c>> with keys 'toInsert', 'toUpdate', and 'toSoftDelete'.
     */
    public static Map<String, List<Agent_Carrier_Credential__c>> prepareCredentialEdit(RI_EnigmaCredentialPayload payload) {
        List<Agent_Carrier_Credential__c> toInsert = new List<Agent_Carrier_Credential__c>();
        List<Agent_Carrier_Credential__c> toUpdate = new List<Agent_Carrier_Credential__c>();
        List<Agent_Carrier_Credential__c> toSoftDelete = new List<Agent_Carrier_Credential__c>();

        List<Agent_Carrier_Credential__c> existingRecords = RI_AgentCarrierCredentialRepo.getCredentialsByIds(payload.recordIds);
        Set<String> newCombos = buildComboSet(payload.states, payload.policyTypes);
        Set<String> existingCombos = getComboSetFromRecords(existingRecords);
        
        toUpdate = getCredentialsToUpdate(existingRecords, newCombos, payload);
        toSoftDelete = getCredentialsToSoftDelete(existingRecords, newCombos);
        toInsert = getCredentialsToInsert(newCombos, existingCombos, payload);

        Map<String, List<Agent_Carrier_Credential__c>> result = new Map<String, List<Agent_Carrier_Credential__c>>();
        result.put('toInsert', toInsert);
        result.put('toUpdate', toUpdate);
        result.put('toSoftDelete', toSoftDelete);
        
        return result;
    }

    /**
     * @description Prepares credential records for multi-edit operation by reusing prepareCredentialEdit for each payload.
     * @param payloads List of credential payloads to edit.
     * @return Map<String, List<Agent_Carrier_Credential__c>> with keys 'toInsert', 'toUpdate', and 'toSoftDelete'.
     */
    public static Map<String, List<Agent_Carrier_Credential__c>> prepareMultiCredentialEdit(List<RI_EnigmaCredentialPayload> payloads) {
        List<Agent_Carrier_Credential__c> allToInsert = new List<Agent_Carrier_Credential__c>();
        List<Agent_Carrier_Credential__c> allToUpdate = new List<Agent_Carrier_Credential__c>();
        List<Agent_Carrier_Credential__c> allToSoftDelete = new List<Agent_Carrier_Credential__c>();

        // Reuse existing prepareCredentialEdit method for each payload
        for (RI_EnigmaCredentialPayload payload : payloads) {
            Map<String, List<Agent_Carrier_Credential__c>> preparedRecords = prepareCredentialEdit(payload);
            allToInsert.addAll(preparedRecords.get('toInsert'));
            allToUpdate.addAll(preparedRecords.get('toUpdate'));
            allToSoftDelete.addAll(preparedRecords.get('toSoftDelete'));
        }

        Map<String, List<Agent_Carrier_Credential__c>> result = new Map<String, List<Agent_Carrier_Credential__c>>();
        result.put('toInsert', allToInsert);
        result.put('toUpdate', allToUpdate);
        result.put('toSoftDelete', allToSoftDelete);
        
        return result;
    }

    /**
     * @description Executes DML operations for credential records.
     * @param toInsert List of records to insert.
     * @param toSoftDelete List of records to soft delete (update).
     * @param toUpdate List of records to update.
     */
    public static void executeCredentialDml(List<Agent_Carrier_Credential__c> toInsert, 
                                           List<Agent_Carrier_Credential__c> toSoftDelete, 
                                           List<Agent_Carrier_Credential__c> toUpdate) {
        
        List<Agent_Carrier_Credential__c> allUpdates = new List<Agent_Carrier_Credential__c>();
        
        if (toUpdate != null && !toUpdate.isEmpty()) {
            allUpdates.addAll(toUpdate);
        }
        
        if (toSoftDelete != null && !toSoftDelete.isEmpty()) {
            allUpdates.addAll(toSoftDelete);
        }
        
        // Execute DML operations
        if (!allUpdates.isEmpty()) {
            update allUpdates;
        }
        
        if (toInsert != null && !toInsert.isEmpty()) {
            insert toInsert;
        }
    }
    
} 