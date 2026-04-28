/**
 * Pure-function helpers for the rating master credential management feature.
 * No DML, no SOQL — just label resolution, validation, and DTO mapping.
 */
public with sharing class RI_RMCredentialHelper {

    /**
     * Resolves the Carrier_Credential_Management__mdt row that should drive label rendering for
     * a given (state, policyType) scope. Mirrors loginEntry.findMatchingLabel (loginEntry.js:687-712).
     *
     * Priority:
     *   1. Row whose Applicable_States__c contains state AND Applicable_Policy_Types__c contains policyType.
     *   2. Row with Is_Default__c = true.
     *   3. null.
     *
     * Empty Applicable_States__c / Applicable_Policy_Types__c on a row mean "applies to all" — those
     * rows match any state/policyType in step 1.
     */
    public static Carrier_Credential_Management__mdt pickLabel(
        List<Carrier_Credential_Management__mdt> labels,
        String state,
        String policyType
    ) {
        if (labels == null || labels.isEmpty()) {
            return null;
        }

        Carrier_Credential_Management__mdt fallback = null;
        for (Carrier_Credential_Management__mdt mdt : labels) {
            if (mdt.Is_Default__c == true && fallback == null) {
                fallback = mdt;
            }
        }

        if (String.isBlank(state) || String.isBlank(policyType)) {
            return fallback;
        }

        for (Carrier_Credential_Management__mdt mdt : labels) {
            if (matchesScope(mdt.Applicable_States__c, state) && matchesScope(mdt.Applicable_Policy_Types__c, policyType)) {
                return mdt;
            }
        }
        return fallback;
    }

    /**
     * Maps a MDT row to the LWC-facing label DTO. Safe to call with null (returns a blank label).
     */
    public static RI_RatingMasterDTO.CredentialLabel toLabelDto(Carrier_Credential_Management__mdt mdt) {
        RI_RatingMasterDTO.CredentialLabel dto = new RI_RatingMasterDTO.CredentialLabel();
        if (mdt == null) {
            dto.usernameLabel = '';
            dto.passwordLabel = '';
            dto.subcodeLabel = '';
            return dto;
        }
        dto.usernameLabel = mdt.Username_Label__c;
        dto.usernameTooltip = mdt.Username_Tooltip__c;
        dto.passwordLabel = mdt.Password_Label__c;
        dto.passwordTooltip = mdt.Password_Tooltip__c;
        dto.subcodeLabel = mdt.SubCode_Label__c;
        dto.subcodeTooltip = mdt.SubCode_Tooltip__c;
        return dto;
    }

    /**
     * Server-side guard for save / update. Mirrors RI_EnigmaServiceHelper.validateCredentialPayload.
     * Throws AuraHandledException with a friendly message when something is missing.
     */
    public class CredentialValidationException extends Exception {}

    public static void validatePayload(RI_RMCredentialPayload payload) {
        if (payload == null) {
            throw new CredentialValidationException('Credential payload is required.');
        }
        if (String.isBlank(payload.carrierCode)) {
            throw new CredentialValidationException('Carrier code is required.');
        }
        if (String.isBlank(payload.state)) {
            throw new CredentialValidationException('State is required.');
        }
        if (String.isBlank(payload.policyType)) {
            throw new CredentialValidationException('Policy type is required.');
        }
        if (String.isBlank(payload.username)) {
            throw new CredentialValidationException('Username is required.');
        }
        if (String.isBlank(payload.password)) {
            throw new CredentialValidationException('Password is required.');
        }
    }

    private static Boolean matchesScope(String csvField, String value) {
        if (String.isBlank(csvField)) {
            return true; // empty applicability = applies to all
        }
        for (String token : csvField.split(';')) {
            if (token != null && token.trim().equalsIgnoreCase(value)) {
                return true;
            }
        }
        return false;
    }
}
