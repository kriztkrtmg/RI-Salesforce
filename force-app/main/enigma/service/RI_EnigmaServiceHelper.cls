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
    public static Map<String, RI_EnigmaCredentialPayload> groupCredentials(
        List<Agent_Carrier_Credential__c> credentials
    ) {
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
        payload.states = cred.Is_Default__c ? new List<String>{ 'All' } : new List<String>{ cred.State__c };
        payload.policyTypes = cred.Is_Default__c ? new List<String>{ 'All' } : new List<String>{ cred.Policy_Type__c };
        payload.recordIds = new List<String>{ cred.Id };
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

        if (!hasValue(payload)) {
            return false;
        }

        // Check if it's not a default credential - handle null as false
        Boolean isDefault = payload.isDefault != null && payload.isDefault;
        if (!isDefault && (payload.states == null || payload.states.isEmpty() || payload.policyTypes == null || payload.policyTypes.isEmpty())) {
        if (
            !payload.isDefault &&
            (payload.states == null ||
            payload.states.isEmpty() ||
            payload.policyTypes == null ||
            payload.policyTypes.isEmpty())
        ) {
            return false;
        }

        return true;
    }

    /**
     * @description Checks if the payload has a value for the given field.
     * @param payload The credential payload to validate.
     * @return Boolean True if the field has a value, false otherwise.
     */
    private static Boolean hasValue(RI_EnigmaCredentialPayload payload) {
        if (
            String.isBlank(payload.carrierCode) ||
            String.isBlank(payload.username) ||
            String.isBlank(payload.password)
        ) {
            return false;
        }
        return true;
    }
}
