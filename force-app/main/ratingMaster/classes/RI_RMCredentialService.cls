/**
 * Service layer for Carrier Credential Management inside Rating Master.
 *
 * Mirrors the Phoenix / Prism MVC pattern: thin controller delegates here, this class delegates
 * to RI_RatingMasterSelector for SOQL, RI_RMCredentialHelper for pure functions, and reuses
 * RI_QuotingCredsHelper for AES256 encryption (single org-wide source for the Enigma key/IV).
 *
 * Reads / writes the existing Agent_Carrier_Credential__c SObject — no schema change.
 * Reads existing Carrier_Credential_Management__mdt records — no MDT schema change.
 */
public with sharing class RI_RMCredentialService {

    /**
     * One round-trip for the credential modal. Returns dynamic labels (state+LOB priority + Is_Default__c
     * fallback) plus the existing credential row (decrypted password) for the given scope, when one exists.
     */
    public static RI_RatingMasterDTO.CredentialContext getContext(
        String carrierCode,
        String carrierName,
        String state,
        String policyType
    ) {
        RI_RatingMasterDTO.CredentialContext ctx = new RI_RatingMasterDTO.CredentialContext();

        List<Carrier_Credential_Management__mdt> labelRows = RI_RatingMasterSelector.queryCredentialLabels(carrierCode);
        ctx.labels = RI_RMCredentialHelper.toLabelDto(
            RI_RMCredentialHelper.pickLabel(labelRows, state, policyType)
        );

        Agent_Carrier_Credential__c existing = RI_RatingMasterSelector.queryAgentCredential(
            UserInfo.getUserId(),
            carrierCode,
            state,
            policyType
        );
        if (existing != null) {
            RI_RatingMasterDTO.CredentialRecord rec = new RI_RatingMasterDTO.CredentialRecord();
            rec.recordId = existing.Id;
            rec.username = existing.Username__c;
            rec.password = String.isBlank(existing.Password__c)
                ? ''
                : RI_QuotingCredsHelper.decryptAndDecodePassword(existing.Password__c);
            rec.subcode = existing.Sub_Code__c;
            ctx.existing = rec;
        }
        return ctx;
    }

    /**
     * Insert a new Agent_Carrier_Credential__c row scoped to (state, policyType). Encrypts the password
     * with the org's AES256 key/IV before persisting.
     */
    public static void save(RI_RMCredentialPayload payload) {
        RI_RMCredentialHelper.validatePayload(payload);
        String encryptedPwd = RI_QuotingCredsHelper.encryptAndEncodePassword(payload.password);
        String portalUrl = resolvePortalUrl(payload);
        RI_HelixCredentialValidator.validate(payload.carrierCode, portalUrl, payload.username, encryptedPwd);
        insert buildRow(payload, encryptedPwd);
    }

    /**
     * In-place update of the existing credential row. Identity columns
     * (Agent / Carrier / State / Policy_Type) are not changed — only the
     * editable fields from the modal (username, password, subcode, label).
     */
    public static void updateCredential(RI_RMCredentialPayload payload) {
        RI_RMCredentialHelper.validatePayload(payload);
        if (String.isBlank(payload.recordId)) {
            throw new RI_RMCredentialHelper.CredentialValidationException(
                'Existing credential record id is required for update.'
            );
        }
        String encryptedPwd = RI_QuotingCredsHelper.encryptAndEncodePassword(payload.password);
        String portalUrl = resolvePortalUrl(payload);
        RI_HelixCredentialValidator.validate(payload.carrierCode, portalUrl, payload.username, encryptedPwd);

        Agent_Carrier_Credential__c row = new Agent_Carrier_Credential__c(
            Id = payload.recordId,
            Username__c = payload.username,
            Password__c = encryptedPwd,
            Sub_Code__c = payload.subcode,
            SubCode_Label__c = String.isNotBlank(payload.subcodeLabel)
                ? payload.subcodeLabel
                : resolveSubcodeLabel(payload),
            Name_Of_Carrier__c = payload.carrierName,
            Is_Deleted__c = false
        );
        update row;
    }

    private static Agent_Carrier_Credential__c buildRow(RI_RMCredentialPayload payload, String encryptedPassword) {
        Agent_Carrier_Credential__c row = new Agent_Carrier_Credential__c();
        row.Agent__c = UserInfo.getUserId();
        row.Carrier_Code__c = payload.carrierCode;
        row.Name_Of_Carrier__c = payload.carrierName;
        row.State__c = payload.state;
        row.Policy_Type__c = payload.policyType;
        row.Username__c = payload.username;
        row.Password__c = encryptedPassword;
        row.Sub_Code__c = payload.subcode;
        row.SubCode_Label__c = String.isNotBlank(payload.subcodeLabel)
            ? payload.subcodeLabel
            : resolveSubcodeLabel(payload);
        row.Is_Default__c = false;
        row.Is_Deleted__c = false;
        return row;
    }

    private static String resolveSubcodeLabel(RI_RMCredentialPayload payload) {
        if (String.isBlank(payload.carrierCode)) {
            return null;
        }
        List<Carrier_Credential_Management__mdt> labels = RI_RatingMasterSelector.queryCredentialLabels(payload.carrierCode);
        Carrier_Credential_Management__mdt mdt = RI_RMCredentialHelper.pickLabel(labels, payload.state, payload.policyType);
        return mdt == null ? null : mdt.SubCode_Label__c;
    }

    private static String resolvePortalUrl(RI_RMCredentialPayload payload) {
        String url = RI_RatingMasterSelector.queryQuotingPortalUrl(
            payload.carrierCode,
            payload.state,
            payload.policyType
        );
        if (String.isBlank(url)) {
            throw new RI_RMCredentialHelper.CredentialValidationException(
                'No quoting portal URL is configured for ' + payload.carrierName +
                ' in ' + payload.state + '. Please contact your administrator.'
            );
        }
        return url;
    }
}
