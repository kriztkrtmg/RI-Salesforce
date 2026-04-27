/**
 * @description Covers Phase 1 exit criterion for CCM:
 *                save / edit / delete / get for Personal (3-field) and
 *                Commercial (multi-field) carriers, tenant scoping,
 *                schema validation, duplicate rejection, verification updates.
 *
 *              Uses an inline EchoEncryptionProvider injected via
 *              RI_CCM_EncryptionService.setProvider — tests never touch a real key.
 *              Schemas are injected via RI_CCM_SchemaResolver.registerSchemaForTest
 *              so tests do not depend on deployed Carrier_Credential_Schema__mdt records.
 *
 *              NOTE: tests assume the running user has the RI_CCM_Admin permission set
 *              (or equivalent FLS on CCM objects/fields). CI must grant it.
 * @group CredentialManagement
 */
@isTest
private class RI_CCM_CredentialService_TEST {
    private static final String TENANT_SF = 'SF';
    private static final String TENANT_AH = 'AH';
    private static final String CARRIER_PERSONAL = 'TEST_PERSONAL';
    private static final String CARRIER_COMMERCIAL = 'TEST_COMMERCIAL';

    // ---------------------------------------------------------------
    // Fixtures
    // ---------------------------------------------------------------

    private static void installDependencies() {
        RI_CCM_EncryptionService.setProvider(new EchoEncryptionProvider());
        RI_CCM_SchemaResolver.clearCache();
        RI_CCM_SchemaResolver.registerSchemaForTest(buildPersonalSchema());
        RI_CCM_SchemaResolver.registerSchemaForTest(buildCommercialSchema());
    }

    private static RI_CCM_SchemaResolver.CarrierSchema buildPersonalSchema() {
        RI_CCM_SchemaResolver.CarrierSchema s = new RI_CCM_SchemaResolver.CarrierSchema();
        s.carrierCode = CARRIER_PERSONAL;
        s.lineCategory = 'Personal';
        s.isActive = true;
        s.fields = new List<RI_CCM_SchemaResolver.FieldSpec>{
            spec('username', 'Username', true, false),
            spec('password', 'Password', true, true),
            spec('subCode', 'Sub Code', false, false)
        };
        return s;
    }

    private static RI_CCM_SchemaResolver.CarrierSchema buildCommercialSchema() {
        // Shape modeled after Chubb (multi-field, mixed secret/non-secret)
        RI_CCM_SchemaResolver.CarrierSchema s = new RI_CCM_SchemaResolver.CarrierSchema();
        s.carrierCode = CARRIER_COMMERCIAL;
        s.lineCategory = 'Commercial';
        s.isActive = true;
        s.fields = new List<RI_CCM_SchemaResolver.FieldSpec>{
            spec('producerCode', 'Producer Code', true, false),
            spec('contractNumber', 'Contract Number', true, false),
            spec('appId', 'App Id', true, true),
            spec('appKey', 'App Key', true, true)
        };
        return s;
    }

    private static RI_CCM_SchemaResolver.FieldSpec spec(
        String key,
        String label,
        Boolean required,
        Boolean isSecret
    ) {
        RI_CCM_SchemaResolver.FieldSpec f = new RI_CCM_SchemaResolver.FieldSpec();
        f.key = key;
        f.label = label;
        f.required = required;
        f.isSecret = isSecret;
        return f;
    }

    private static RI_CCM_CredentialDTO.Credential personalDto(String tenant, String agent) {
        RI_CCM_CredentialDTO.Credential dto = new RI_CCM_CredentialDTO.Credential();
        dto.tenantCode = tenant;
        dto.externalAgentId = agent;
        dto.carrierCode = CARRIER_PERSONAL;
        dto.policyType = 'AUTO';
        dto.state = 'GA';
        dto.fields = new List<RI_CCM_CredentialDTO.Field>{
            new RI_CCM_CredentialDTO.Field('username', 'alice', false),
            new RI_CCM_CredentialDTO.Field('password', 's3cret', true)
        };
        return dto;
    }

    private static RI_CCM_CredentialDTO.Credential commercialDto(String tenant, String agent) {
        RI_CCM_CredentialDTO.Credential dto = new RI_CCM_CredentialDTO.Credential();
        dto.tenantCode = tenant;
        dto.externalAgentId = agent;
        dto.carrierCode = CARRIER_COMMERCIAL;
        dto.policyType = 'BOP';
        dto.fields = new List<RI_CCM_CredentialDTO.Field>{
            new RI_CCM_CredentialDTO.Field('producerCode', 'P-123', false),
            new RI_CCM_CredentialDTO.Field('contractNumber', 'C-456', false),
            new RI_CCM_CredentialDTO.Field('appId', 'app-789', true),
            new RI_CCM_CredentialDTO.Field('appKey', 'key-abc', true)
        };
        return dto;
    }

    private static RI_CCM_CredentialDTO.Field findField(RI_CCM_CredentialDTO.Credential dto, String key) {
        for (RI_CCM_CredentialDTO.Field f : dto.fields) {
            if (f.key == key) {
                return f;
            }
        }
        return null;
    }

    // ---------------------------------------------------------------
    // Save + get — Personal
    // ---------------------------------------------------------------

    @isTest
    static void savePersonalCredential_persistsAllFieldsAndDecryptsOnRead() {
        installDependencies();
        RI_CCM_CredentialDTO.Credential dto = personalDto(TENANT_SF, 'AGENT-001');

        Test.startTest();
        Id newId = RI_CCM_CredentialService.saveCredential(dto);
        Test.stopTest();

        System.assertNotEquals(null, newId, 'Save should return an id');
        RI_CCM_CredentialDTO.Credential got = RI_CCM_CredentialService.getCredentialById(newId, TENANT_SF);
        System.assertNotEquals(null, got, 'Record should be readable');
        System.assertEquals(CARRIER_PERSONAL, got.carrierCode);
        System.assertEquals('Personal', got.lineCategory);
        System.assertEquals('GA', got.state);
        System.assertEquals('AUTO', got.policyType);
        System.assertEquals('Unverified', got.verificationStatus);
        System.assertEquals('alice', findField(got, 'username').value, 'Username decrypted');
        System.assertEquals('s3cret', findField(got, 'password').value, 'Password decrypted');
        System.assertEquals(true, findField(got, 'password').isSecret, 'Password marked secret from schema');
        System.assertEquals(false, findField(got, 'username').isSecret, 'Username not marked secret');
    }

    @isTest
    static void saveCredential_persistsCiphertextNotPlaintext() {
        installDependencies();
        Id newId = RI_CCM_CredentialService.saveCredential(personalDto(TENANT_SF, 'AGENT-002'));

        List<Carrier_Credential_Field__c> rows = [
            SELECT Key__c, Value__c
            FROM Carrier_Credential_Field__c
            WHERE Credential__c = :newId
        ];
        for (Carrier_Credential_Field__c r : rows) {
            System.assert(r.Value__c.startsWith('v0:'), 'Value should be versioned ciphertext');
            System.assert(!r.Value__c.contains('s3cret'), 'Plaintext must never hit the DB');
            System.assert(!r.Value__c.contains('alice'), 'Plaintext must never hit the DB');
        }
    }

    // ---------------------------------------------------------------
    // Save + get — Commercial (multi-field)
    // ---------------------------------------------------------------

    @isTest
    static void saveCommercialCredential_persistsAllFourFields() {
        installDependencies();
        RI_CCM_CredentialDTO.Credential dto = commercialDto(TENANT_SF, 'AGENT-003');

        Test.startTest();
        Id newId = RI_CCM_CredentialService.saveCredential(dto);
        Test.stopTest();

        RI_CCM_CredentialDTO.Credential got = RI_CCM_CredentialService.getCredentialById(newId, TENANT_SF);
        System.assertEquals('Commercial', got.lineCategory);
        System.assertEquals(4, got.fields.size(), 'All four commercial fields round-tripped');
        System.assertEquals('P-123', findField(got, 'producerCode').value);
        System.assertEquals('C-456', findField(got, 'contractNumber').value);
        System.assertEquals('app-789', findField(got, 'appId').value);
        System.assertEquals('key-abc', findField(got, 'appKey').value);
        System.assertEquals(true, findField(got, 'appKey').isSecret);
        System.assertEquals(false, findField(got, 'producerCode').isSecret);
    }

    // ---------------------------------------------------------------
    // Edit
    // ---------------------------------------------------------------

    @isTest
    static void editCredential_softDeletesOldAndInsertsNew() {
        installDependencies();
        Id originalId = RI_CCM_CredentialService.saveCredential(personalDto(TENANT_SF, 'AGENT-004'));

        RI_CCM_CredentialDTO.Credential updated = personalDto(TENANT_SF, 'AGENT-004');
        updated.fields = new List<RI_CCM_CredentialDTO.Field>{
            new RI_CCM_CredentialDTO.Field('username', 'alice', false),
            new RI_CCM_CredentialDTO.Field('password', 'newSecret', true)
        };

        Test.startTest();
        Id replacementId = RI_CCM_CredentialService.editCredential(originalId, updated);
        Test.stopTest();

        System.assertNotEquals(originalId, replacementId, 'Edit should produce a new record');

        Carrier_Credential__c oldRow = [SELECT Is_Deleted__c FROM Carrier_Credential__c WHERE Id = :originalId];
        System.assertEquals(true, oldRow.Is_Deleted__c, 'Old record soft-deleted');

        RI_CCM_CredentialDTO.Credential got = RI_CCM_CredentialService.getCredentialById(replacementId, TENANT_SF);
        System.assertEquals('newSecret', findField(got, 'password').value, 'New password on replacement');
    }

    // ---------------------------------------------------------------
    // Delete
    // ---------------------------------------------------------------

    @isTest
    static void deleteCredential_setsIsDeletedFlag() {
        installDependencies();
        Id newId = RI_CCM_CredentialService.saveCredential(personalDto(TENANT_SF, 'AGENT-005'));

        Test.startTest();
        Boolean result = RI_CCM_CredentialService.deleteCredential(newId, TENANT_SF);
        Test.stopTest();

        System.assertEquals(true, result);
        Carrier_Credential__c row = [SELECT Is_Deleted__c FROM Carrier_Credential__c WHERE Id = :newId];
        System.assertEquals(true, row.Is_Deleted__c);

        System.assertEquals(
            null,
            RI_CCM_CredentialService.getCredentialById(newId, TENANT_SF),
            'Soft-deleted records should not be returned by default reads'
        );
    }

    @isTest
    static void deleteCredential_returnsFalseForUnknownId() {
        installDependencies();
        Carrier_Credential__c ghost = new Carrier_Credential__c(
            Tenant_Code__c = TENANT_SF,
            External_Agent_Id__c = 'GHOST',
            Carrier_Code__c = CARRIER_PERSONAL,
            Line_Category__c = 'Personal',
            Verification_Status__c = 'Unverified'
        );
        insert ghost;
        delete ghost;

        Boolean result = RI_CCM_CredentialService.deleteCredential(ghost.Id, TENANT_SF);
        System.assertEquals(false, result, 'Deleting a non-existent record returns false');
    }

    // ---------------------------------------------------------------
    // Schema validation
    // ---------------------------------------------------------------

    @isTest
    static void saveCredential_rejectsUnknownFieldKey() {
        installDependencies();
        RI_CCM_CredentialDTO.Credential dto = personalDto(TENANT_SF, 'AGENT-006');
        dto.fields.add(new RI_CCM_CredentialDTO.Field('bogus', 'x', false));

        try {
            RI_CCM_CredentialService.saveCredential(dto);
            System.assert(false, 'Unknown field should have been rejected');
        } catch (RI_CCM_SchemaResolver.SchemaValidationException e) {
            System.assert(e.getMessage().contains('bogus'), 'Error should name the offending field');
        }
    }

    @isTest
    static void saveCredential_rejectsMissingRequiredField() {
        installDependencies();
        RI_CCM_CredentialDTO.Credential dto = personalDto(TENANT_SF, 'AGENT-007');
        dto.fields = new List<RI_CCM_CredentialDTO.Field>{
            new RI_CCM_CredentialDTO.Field('username', 'alice', false)
            // password missing
        };

        try {
            RI_CCM_CredentialService.saveCredential(dto);
            System.assert(false, 'Missing required field should have been rejected');
        } catch (RI_CCM_SchemaResolver.SchemaValidationException e) {
            System.assert(e.getMessage().contains('password'), 'Error should name the missing field');
        }
    }

    @isTest
    static void saveCredential_rejectsBlankValueForRequiredField() {
        installDependencies();
        RI_CCM_CredentialDTO.Credential dto = personalDto(TENANT_SF, 'AGENT-008');
        findField(dto, 'password').value = '   ';

        try {
            RI_CCM_CredentialService.saveCredential(dto);
            System.assert(false, 'Blank required value should have been rejected');
        } catch (RI_CCM_SchemaResolver.SchemaValidationException e) {
            System.assert(e.getMessage().contains('password'));
        }
    }

    @isTest
    static void saveCredential_rejectsUnknownCarrier() {
        installDependencies();
        RI_CCM_CredentialDTO.Credential dto = personalDto(TENANT_SF, 'AGENT-009');
        dto.carrierCode = 'NO_SUCH_CARRIER';

        try {
            RI_CCM_CredentialService.saveCredential(dto);
            System.assert(false, 'Unknown carrier should have been rejected');
        } catch (RI_CCM_SchemaResolver.SchemaValidationException e) {
            System.assert(e.getMessage().contains('NO_SUCH_CARRIER'));
        }
    }

    // ---------------------------------------------------------------
    // Service-level validation
    // ---------------------------------------------------------------

    @isTest
    static void saveCredential_rejectsNullPayload() {
        installDependencies();
        try {
            RI_CCM_CredentialService.saveCredential(null);
            System.assert(false);
        } catch (RI_CCM_CredentialService.ServiceException e) {
            System.assert(e.getMessage().contains('payload'));
        }
    }

    @isTest
    static void saveCredential_rejectsBlankTenantCode() {
        installDependencies();
        RI_CCM_CredentialDTO.Credential dto = personalDto(null, 'AGENT-010');
        try {
            RI_CCM_CredentialService.saveCredential(dto);
            System.assert(false);
        } catch (RI_CCM_CredentialService.ServiceException e) {
            System.assert(e.getMessage().contains('tenantCode'));
        }
    }

    // ---------------------------------------------------------------
    // Duplicate detection
    // ---------------------------------------------------------------

    @isTest
    static void saveCredential_rejectsDuplicateOnUniquenessKey() {
        installDependencies();
        RI_CCM_CredentialService.saveCredential(personalDto(TENANT_SF, 'AGENT-011'));

        RI_CCM_CredentialDTO.Credential second = personalDto(TENANT_SF, 'AGENT-011');
        try {
            RI_CCM_CredentialService.saveCredential(second);
            System.assert(false, 'Duplicate key should have been rejected');
        } catch (RI_CCM_CredentialService.ServiceException e) {
            System.assert(e.getMessage().toLowerCase().contains('already'), e.getMessage());
        }
    }

    @isTest
    static void saveCredential_allowsSameKeyAcrossDifferentTenants() {
        installDependencies();
        Id sfId = RI_CCM_CredentialService.saveCredential(personalDto(TENANT_SF, 'AGENT-012'));
        Id ahId = RI_CCM_CredentialService.saveCredential(personalDto(TENANT_AH, 'AGENT-012'));

        System.assertNotEquals(null, sfId);
        System.assertNotEquals(null, ahId);
        System.assertNotEquals(sfId, ahId, 'Two tenants should produce distinct records');
    }

    // ---------------------------------------------------------------
    // Tenant scoping
    // ---------------------------------------------------------------

    @isTest
    static void getCredentialById_crossTenantReturnsNull() {
        installDependencies();
        Id sfId = RI_CCM_CredentialService.saveCredential(personalDto(TENANT_SF, 'AGENT-013'));

        RI_CCM_CredentialDTO.Credential crossRead = RI_CCM_CredentialService.getCredentialById(sfId, TENANT_AH);
        System.assertEquals(null, crossRead, 'AH tenant must not read SF credentials');
    }

    @isTest
    static void findCredentials_filterOnlyReturnsTenantScopedRows() {
        installDependencies();
        RI_CCM_CredentialService.saveCredential(personalDto(TENANT_SF, 'AGENT-014'));
        RI_CCM_CredentialService.saveCredential(personalDto(TENANT_AH, 'AGENT-014'));

        RI_CCM_CredentialDTO.Filter filter = new RI_CCM_CredentialDTO.Filter();
        filter.tenantCode = TENANT_SF;
        filter.externalAgentId = 'AGENT-014';

        List<RI_CCM_CredentialDTO.Credential> results = RI_CCM_CredentialService.findCredentials(filter);
        System.assertEquals(1, results.size(), 'Should see only SF row');
        System.assertEquals(TENANT_SF, results[0].tenantCode);
    }

    @isTest
    static void findCredentials_rejectsMissingTenantCode() {
        installDependencies();
        try {
            RI_CCM_CredentialService.findCredentials(new RI_CCM_CredentialDTO.Filter());
            System.assert(false);
        } catch (RI_CCM_CredentialService.ServiceException e) {
            System.assert(e.getMessage().contains('tenantCode'));
        }
    }

    // ---------------------------------------------------------------
    // Verification lifecycle
    // ---------------------------------------------------------------

    @isTest
    static void recordVerificationResult_updatesStatusAndTimestamp() {
        installDependencies();
        Id newId = RI_CCM_CredentialService.saveCredential(personalDto(TENANT_SF, 'AGENT-015'));

        Test.startTest();
        RI_CCM_CredentialService.recordVerificationResult(newId, TENANT_SF, 'Verified', null);
        Test.stopTest();

        Carrier_Credential__c row = [
            SELECT Verification_Status__c, Last_Verified_At__c, Last_Verification_Error__c
            FROM Carrier_Credential__c
            WHERE Id = :newId
        ];
        System.assertEquals('Verified', row.Verification_Status__c);
        System.assertNotEquals(null, row.Last_Verified_At__c);
        System.assertEquals(null, row.Last_Verification_Error__c);
    }

    @isTest
    static void recordVerificationResult_capturesErrorOnFailure() {
        installDependencies();
        Id newId = RI_CCM_CredentialService.saveCredential(personalDto(TENANT_SF, 'AGENT-016'));

        RI_CCM_CredentialService.recordVerificationResult(
            newId,
            TENANT_SF,
            'Failed',
            'carrier rejected credentials'
        );

        Carrier_Credential__c row = [
            SELECT Verification_Status__c, Last_Verification_Error__c
            FROM Carrier_Credential__c
            WHERE Id = :newId
        ];
        System.assertEquals('Failed', row.Verification_Status__c);
        System.assertEquals('carrier rejected credentials', row.Last_Verification_Error__c);
    }

    // ---------------------------------------------------------------
    // Encryption service seam
    // ---------------------------------------------------------------

    @isTest
    static void encryptionService_throwsWhenNoProviderRegistered() {
        // No installDependencies() — provider override not set
        RI_CCM_EncryptionService.setProvider(null);
        try {
            RI_CCM_EncryptionService.encrypt('SF', 'hello');
            System.assert(false, 'Should have thrown');
        } catch (RI_CCM_EncryptionService.EncryptionNotConfiguredException e) {
            System.assert(true);
        }
    }

    // ---------------------------------------------------------------
    // Inline echo provider — test-only
    // ---------------------------------------------------------------

    /**
     * @description Trivial provider that base64-wraps the plaintext. Round-trips
     *              losslessly so tests can assert decrypted values. NEVER ship.
     */
    private class EchoEncryptionProvider implements RI_CCM_IEncryptionProvider {
        public String encrypt(String tenantCode, String plaintext) {
            if (plaintext == null) {
                return null;
            }
            return 'v0:' + EncodingUtil.base64Encode(Blob.valueOf(plaintext));
        }

        public String decrypt(String tenantCode, String ciphertext) {
            if (ciphertext == null) {
                return null;
            }
            String b64 = ciphertext.substringAfter(':');
            return EncodingUtil.base64Decode(b64).toString();
        }

        public String getActiveKeyVersion(String tenantCode) {
            return 'v0';
        }
    }
}
