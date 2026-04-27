/**
 * @description Orchestration layer for CCM credential lifecycle.
 *              Responsibilities:
 *                - enforce tenant scoping
 *                - validate field sets against Carrier_Credential_Schema__mdt
 *                - encrypt values via RI_CCM_EncryptionService before DML
 *                - decrypt values on read (plaintext only on the way out of this layer
 *                  to in-process callers; the outbound REST API re-encrypts or masks
 *                  based on consumer profile)
 *                - prevent duplicates for the same (tenant, agent, carrier, state, policyType)
 *                - preserve the edit-as-replace (soft-delete old + insert new) pattern
 *
 *              Callers: RI_CCM_CredentialController (LWC), RI_CCM_OutboundApi (REST).
 * @group CredentialManagement
 */
public with sharing class RI_CCM_CredentialService {
    public class ServiceException extends Exception {
    }

    // ---------------------------------------------------------------
    // Save / edit / delete
    // ---------------------------------------------------------------

    /**
     * @description Creates a new credential. The tenantCode on the DTO is authoritative —
     *              callers (controller / REST) are responsible for setting it from auth
     *              context, not from client input.
     */
    public static Id saveCredential(RI_CCM_CredentialDTO.Credential dto) {
        validateForSave(dto);
        RI_CCM_SchemaResolver.CarrierSchema schema = RI_CCM_SchemaResolver.getSchema(dto.carrierCode);
        RI_CCM_SchemaResolver.validateAndDecorate(dto.carrierCode, dto.fields);

        if (
            RI_CCM_CredentialRepo.existsForKey(
                dto.tenantCode,
                dto.externalAgentId,
                dto.carrierCode,
                dto.state,
                dto.policyType,
                null
            )
        ) {
            throw new ServiceException(
                'A credential already exists for this agent + carrier + state + policy type.'
            );
        }

        Carrier_Credential__c parent = toParent(dto, schema);
        List<Carrier_Credential_Field__c> rows = toEncryptedFieldRows(dto);
        return RI_CCM_CredentialRepo.insertCredential(parent, rows);
    }

    /**
     * @description Edits an existing credential. Soft-deletes the old record and
     *              inserts a new one so every value change is independently auditable.
     */
    public static Id editCredential(Id existingId, RI_CCM_CredentialDTO.Credential dto) {
        if (existingId == null) {
            throw new ServiceException('existingId is required for edit.');
        }
        validateForSave(dto);
        RI_CCM_SchemaResolver.CarrierSchema schema = RI_CCM_SchemaResolver.getSchema(dto.carrierCode);
        RI_CCM_SchemaResolver.validateAndDecorate(dto.carrierCode, dto.fields);

        if (
            RI_CCM_CredentialRepo.existsForKey(
                dto.tenantCode,
                dto.externalAgentId,
                dto.carrierCode,
                dto.state,
                dto.policyType,
                existingId
            )
        ) {
            throw new ServiceException(
                'Another credential already exists for this agent + carrier + state + policy type.'
            );
        }

        Carrier_Credential__c parent = toParent(dto, schema);
        List<Carrier_Credential_Field__c> rows = toEncryptedFieldRows(dto);
        return RI_CCM_CredentialRepo.replaceCredential(existingId, dto.tenantCode, parent, rows);
    }

    public static Boolean deleteCredential(Id credentialId, String tenantCode) {
        if (credentialId == null || String.isBlank(tenantCode)) {
            throw new ServiceException('credentialId and tenantCode are required.');
        }
        return RI_CCM_CredentialRepo.softDelete(credentialId, tenantCode);
    }

    // ---------------------------------------------------------------
    // Reads
    // ---------------------------------------------------------------

    /**
     * @description Returns credentials matching a filter with values decrypted.
     *              Callers should mask secret values before returning to untrusted
     *              consumers (the outbound API does this per consumer profile).
     */
    public static List<RI_CCM_CredentialDTO.Credential> findCredentials(RI_CCM_CredentialDTO.Filter filter) {
        if (filter == null || String.isBlank(filter.tenantCode)) {
            throw new ServiceException('Filter.tenantCode is required.');
        }
        List<Carrier_Credential__c> rows = RI_CCM_CredentialRepo.findByFilter(filter);
        List<RI_CCM_CredentialDTO.Credential> result = new List<RI_CCM_CredentialDTO.Credential>();
        for (Carrier_Credential__c row : rows) {
            result.add(toDto(row, true));
        }
        return result;
    }

    /**
     * @description Returns a single credential by id, scoped to the caller's tenant.
     *              Values are decrypted; no masking is applied at this layer.
     */
    public static RI_CCM_CredentialDTO.Credential getCredentialById(Id credentialId, String tenantCode) {
        if (credentialId == null || String.isBlank(tenantCode)) {
            throw new ServiceException('credentialId and tenantCode are required.');
        }
        Carrier_Credential__c row = RI_CCM_CredentialRepo.findById(credentialId, tenantCode);
        return row == null ? null : toDto(row, true);
    }

    // ---------------------------------------------------------------
    // Verification status updates
    // ---------------------------------------------------------------

    public static void recordVerificationResult(
        Id credentialId,
        String tenantCode,
        String status,
        String errorMessage
    ) {
        if (credentialId == null || String.isBlank(tenantCode) || String.isBlank(status)) {
            throw new ServiceException('credentialId, tenantCode, status are required.');
        }
        RI_CCM_CredentialRepo.updateVerification(credentialId, tenantCode, status, errorMessage);
    }

    // ---------------------------------------------------------------
    // Mapping helpers
    // ---------------------------------------------------------------

    private static void validateForSave(RI_CCM_CredentialDTO.Credential dto) {
        if (dto == null) {
            throw new ServiceException('Credential payload is required.');
        }
        if (String.isBlank(dto.tenantCode)) {
            throw new ServiceException('tenantCode is required.');
        }
        if (String.isBlank(dto.externalAgentId)) {
            throw new ServiceException('externalAgentId is required.');
        }
        if (String.isBlank(dto.carrierCode)) {
            throw new ServiceException('carrierCode is required.');
        }
    }

    private static Carrier_Credential__c toParent(
        RI_CCM_CredentialDTO.Credential dto,
        RI_CCM_SchemaResolver.CarrierSchema schema
    ) {
        Carrier_Credential__c parent = new Carrier_Credential__c();
        parent.Tenant_Code__c = dto.tenantCode;
        parent.External_Agent_Id__c = dto.externalAgentId;
        parent.Carrier_Code__c = dto.carrierCode;
        parent.Line_Category__c = schema != null ? schema.lineCategory : dto.lineCategory;
        parent.Policy_Type__c = dto.policyType;
        parent.State__c = dto.state;
        parent.Is_Default__c = dto.isDefault == true;
        parent.Is_Deleted__c = false;
        parent.Verification_Status__c = 'Unverified';
        return parent;
    }

    private static List<Carrier_Credential_Field__c> toEncryptedFieldRows(RI_CCM_CredentialDTO.Credential dto) {
        List<Carrier_Credential_Field__c> rows = new List<Carrier_Credential_Field__c>();
        if (dto.fields == null) {
            return rows;
        }
        for (RI_CCM_CredentialDTO.Field f : dto.fields) {
            if (f == null || String.isBlank(f.key)) {
                continue;
            }
            Carrier_Credential_Field__c row = new Carrier_Credential_Field__c();
            row.Key__c = f.key;
            row.Is_Secret__c = f.isSecret == true;
            row.Value__c = f.value == null
                ? null
                : RI_CCM_EncryptionService.encrypt(dto.tenantCode, f.value);
            rows.add(row);
        }
        return rows;
    }

    private static RI_CCM_CredentialDTO.Credential toDto(Carrier_Credential__c row, Boolean decryptValues) {
        RI_CCM_CredentialDTO.Credential dto = new RI_CCM_CredentialDTO.Credential();
        dto.id = row.Id;
        dto.tenantCode = row.Tenant_Code__c;
        dto.externalAgentId = row.External_Agent_Id__c;
        dto.carrierCode = row.Carrier_Code__c;
        dto.lineCategory = row.Line_Category__c;
        dto.policyType = row.Policy_Type__c;
        dto.state = row.State__c;
        dto.isDefault = row.Is_Default__c;
        dto.verificationStatus = row.Verification_Status__c;
        dto.lastVerifiedAt = row.Last_Verified_At__c;
        dto.lastVerificationError = row.Last_Verification_Error__c;

        if (row.Fields__r != null) {
            for (Carrier_Credential_Field__c f : row.Fields__r) {
                RI_CCM_CredentialDTO.Field fieldDto = new RI_CCM_CredentialDTO.Field();
                fieldDto.key = f.Key__c;
                fieldDto.isSecret = f.Is_Secret__c;
                if (decryptValues && String.isNotBlank(f.Value__c)) {
                    fieldDto.value = RI_CCM_EncryptionService.decrypt(row.Tenant_Code__c, f.Value__c);
                } else {
                    fieldDto.value = null;
                }
                dto.fields.add(fieldDto);
            }
        }
        return dto;
    }
}
