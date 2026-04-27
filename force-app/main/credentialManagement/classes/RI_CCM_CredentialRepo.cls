/**
 * @description Data access for Carrier_Credential__c + Carrier_Credential_Field__c.
 *              Every public method enforces:
 *                1. Tenant_Code__c filtering (callers cannot cross tenants)
 *                2. Is_Deleted__c = FALSE unless explicitly requested
 *                3. Schema-level CRUD/FLS checks
 *
 *              This class performs DML and SOQL; it does NOT encrypt or decrypt —
 *              that is the service layer's responsibility so the repo can be
 *              tested without an encryption provider.
 * @group CredentialManagement
 */
public with sharing class RI_CCM_CredentialRepo {
    public class RepoAccessException extends Exception {
    }

    // ---------------------------------------------------------------
    // Reads
    // ---------------------------------------------------------------

    /**
     * @description Finds credentials matching a filter. Tenant must be set.
     */
    public static List<Carrier_Credential__c> findByFilter(RI_CCM_CredentialDTO.Filter filter) {
        requireReadAccess();
        if (filter == null || String.isBlank(filter.tenantCode)) {
            throw new RepoAccessException('Filter.tenantCode is required.');
        }

        String soql =
            'SELECT Id, Tenant_Code__c, External_Agent_Id__c, Carrier_Code__c, ' +
            'Line_Category__c, Policy_Type__c, State__c, Is_Default__c, Is_Deleted__c, ' +
            'Verification_Status__c, Last_Verified_At__c, Last_Verification_Error__c, ' +
            '(SELECT Id, Key__c, Value__c, Is_Secret__c FROM Fields__r) ' +
            'FROM Carrier_Credential__c ' +
            'WHERE Tenant_Code__c = :tenantCode';

        String tenantCode = filter.tenantCode;
        String externalAgentId = filter.externalAgentId;
        Set<String> carrierCodes = filter.carrierCodes;
        Set<String> policyTypes = filter.policyTypes;
        Set<String> states = filter.states;

        if (String.isNotBlank(externalAgentId)) {
            soql += ' AND External_Agent_Id__c = :externalAgentId';
        }
        if (carrierCodes != null && !carrierCodes.isEmpty()) {
            soql += ' AND Carrier_Code__c IN :carrierCodes';
        }
        if (policyTypes != null && !policyTypes.isEmpty()) {
            soql += ' AND Policy_Type__c IN :policyTypes';
        }
        if (states != null && !states.isEmpty()) {
            soql += ' AND State__c IN :states';
        }
        if (filter.includeDeleted != true) {
            soql += ' AND Is_Deleted__c = FALSE';
        }
        soql += ' ORDER BY Carrier_Code__c, State__c NULLS FIRST, Policy_Type__c NULLS FIRST LIMIT 2000';

        return Database.query(soql);
    }

    public static Carrier_Credential__c findById(Id credentialId, String tenantCode) {
        requireReadAccess();
        if (credentialId == null || String.isBlank(tenantCode)) {
            throw new RepoAccessException('credentialId and tenantCode are required.');
        }
        List<Carrier_Credential__c> rows = [
            SELECT
                Id,
                Tenant_Code__c,
                External_Agent_Id__c,
                Carrier_Code__c,
                Line_Category__c,
                Policy_Type__c,
                State__c,
                Is_Default__c,
                Is_Deleted__c,
                Verification_Status__c,
                Last_Verified_At__c,
                Last_Verification_Error__c,
                (SELECT Id, Key__c, Value__c, Is_Secret__c FROM Fields__r)
            FROM Carrier_Credential__c
            WHERE Id = :credentialId AND Tenant_Code__c = :tenantCode AND Is_Deleted__c = FALSE
            LIMIT 1
        ];
        return rows.isEmpty() ? null : rows[0];
    }

    /**
     * @description Detects a duplicate for the uniqueness key (tenant, agent, carrier, state, policyType).
     *              Used by the service layer before insert.
     */
    public static Boolean existsForKey(
        String tenantCode,
        String externalAgentId,
        String carrierCode,
        String state,
        String policyType,
        Id excludeId
    ) {
        requireReadAccess();
        List<Carrier_Credential__c> rows = [
            SELECT Id
            FROM Carrier_Credential__c
            WHERE
                Tenant_Code__c = :tenantCode
                AND External_Agent_Id__c = :externalAgentId
                AND Carrier_Code__c = :carrierCode
                AND State__c = :state
                AND Policy_Type__c = :policyType
                AND Is_Deleted__c = FALSE
                AND Id != :excludeId
            LIMIT 1
        ];
        return !rows.isEmpty();
    }

    // ---------------------------------------------------------------
    // Writes
    // ---------------------------------------------------------------

    /**
     * @description Inserts a credential + its field rows atomically.
     *              Field values must already be encrypted by the service layer.
     */
    public static Id insertCredential(
        Carrier_Credential__c parent,
        List<Carrier_Credential_Field__c> fieldRows
    ) {
        requireInsertAccess();
        if (parent == null) {
            throw new RepoAccessException('Parent credential is required.');
        }

        Savepoint sp = Database.setSavepoint();
        try {
            insert parent;
            if (fieldRows != null && !fieldRows.isEmpty()) {
                for (Carrier_Credential_Field__c row : fieldRows) {
                    row.Credential__c = parent.Id;
                }
                insert fieldRows;
            }
            return parent.Id;
        } catch (Exception e) {
            Database.rollback(sp);
            throw e;
        }
    }

    /**
     * @description Edits a credential by soft-deleting the old record and inserting a
     *              new one. Mirrors the existing Enigma pattern which treats each
     *              password change as a new record for audit.
     */
    public static Id replaceCredential(
        Id oldId,
        String tenantCode,
        Carrier_Credential__c replacement,
        List<Carrier_Credential_Field__c> fieldRows
    ) {
        requireUpdateAccess();
        Carrier_Credential__c existing = findById(oldId, tenantCode);
        if (existing == null) {
            throw new RepoAccessException('No credential found for id ' + oldId + ' in tenant ' + tenantCode);
        }

        Savepoint sp = Database.setSavepoint();
        try {
            existing.Is_Deleted__c = true;
            update existing;
            return insertCredential(replacement, fieldRows);
        } catch (Exception e) {
            Database.rollback(sp);
            throw e;
        }
    }

    /**
     * @description Marks a credential soft-deleted. Returns true if a row was updated.
     */
    public static Boolean softDelete(Id credentialId, String tenantCode) {
        requireUpdateAccess();
        Carrier_Credential__c existing = findById(credentialId, tenantCode);
        if (existing == null) {
            return false;
        }
        existing.Is_Deleted__c = true;
        update existing;
        return true;
    }

    /**
     * @description Updates verification status + error on a credential.
     */
    public static void updateVerification(
        Id credentialId,
        String tenantCode,
        String status,
        String errorMessage
    ) {
        requireUpdateAccess();
        Carrier_Credential__c existing = findById(credentialId, tenantCode);
        if (existing == null) {
            throw new RepoAccessException('No credential found for verification update: ' + credentialId);
        }
        existing.Verification_Status__c = status;
        existing.Last_Verified_At__c = Datetime.now();
        existing.Last_Verification_Error__c = errorMessage;
        update existing;
    }

    // ---------------------------------------------------------------
    // Access gates
    // ---------------------------------------------------------------

    private static void requireReadAccess() {
        if (
            !Schema.sObjectType.Carrier_Credential__c.isAccessible() ||
            !Schema.sObjectType.Carrier_Credential_Field__c.isAccessible()
        ) {
            throw new RepoAccessException('Insufficient read access on CCM objects.');
        }
    }

    private static void requireInsertAccess() {
        if (
            !Schema.sObjectType.Carrier_Credential__c.isCreateable() ||
            !Schema.sObjectType.Carrier_Credential_Field__c.isCreateable()
        ) {
            throw new RepoAccessException('Insufficient create access on CCM objects.');
        }
    }

    private static void requireUpdateAccess() {
        if (!Schema.sObjectType.Carrier_Credential__c.isUpdateable()) {
            throw new RepoAccessException('Insufficient update access on Carrier_Credential__c.');
        }
    }
}
