/**
 * @description Test class for RI_ApplicantXrefCriteriaService and RI_ApplicantXrefCriteriaDto
 * @group Rating and Quoting - Xref
 */
@isTest
private class RI_ApplicantXrefCriteriaService_TEST {
    
    private static final String TEST_ACCOUNT_ID = generateTestId(Account.SObjectType, 1);
    private static final String TEST_ACCOUNT_ID_2 = generateTestId(Account.SObjectType, 2);
    private static final String TEST_POLICY_ID_1 = generateTestId(VRNA__Policy__c.SObjectType, 1);
    private static final String TEST_POLICY_ID_2 = generateTestId(VRNA__Policy__c.SObjectType, 2);
    private static final String TEST_POLICY_ID_3 = generateTestId(VRNA__Policy__c.SObjectType, 3);
    private static final String POLICY_TYPE_AUTO = 'AUTO';
    private static final String POLICY_TYPE_HOME = 'HOME';
    
    /**
     * @description Generates a synthetic test ID for a given SObject type
     * @param sObjectType The SObject type to generate an ID for
     * @param sequence A unique sequence number for the ID
     * @return String A valid-format Salesforce ID for the given SObject type
     */
    private static String generateTestId(Schema.SObjectType sObjectType, Integer sequence) {
        String keyPrefix = sObjectType.getDescribe(SObjectDescribeOptions.DEFERRED).getKeyPrefix();
        String sequencePadded = String.valueOf(sequence).leftPad(12, '0');
        return keyPrefix + sequencePadded + 'AAA';
    }
    
    // ============ DTO TESTS ============
    
    @isTest
    static void testDtoDefaultConstructor() {
        RI_ApplicantXrefCriteriaDto dto = new RI_ApplicantXrefCriteriaDto();
        
        System.assertEquals(null, dto.accountId, 'AccountId should be null');
        System.assertNotEquals(null, dto.policyIds, 'PolicyIds should be initialized');
        System.assertEquals(0, dto.policyIds.size(), 'PolicyIds should be empty');
        System.assertNotEquals(null, dto.policyTypes, 'PolicyTypes should be initialized');
        System.assertEquals(0, dto.policyTypes.size(), 'PolicyTypes should be empty');
        System.assertNotEquals(null, dto.supersededPolicyIds, 'SupersededPolicyIds should be initialized');
        System.assertEquals(0, dto.supersededPolicyIds.size(), 'SupersededPolicyIds should be empty');
    }
    
    @isTest
    static void testDtoBuilder() {
        RI_ApplicantXrefCriteriaDto dto = new RI_ApplicantXrefCriteriaDto.Builder()
            .withAccountId(TEST_ACCOUNT_ID)
            .withPolicyIds(new List<String>{ TEST_POLICY_ID_1 })
            .withPolicyTypes(new List<String>{ POLICY_TYPE_AUTO })
            .withSupersededPolicyIds(new List<String>{ TEST_POLICY_ID_2 })
            .build();
        
        System.assertEquals(TEST_ACCOUNT_ID, dto.accountId, 'AccountId should match');
        System.assertEquals(1, dto.policyIds.size(), 'Should have 1 policy ID');
        System.assertEquals(TEST_POLICY_ID_1, dto.policyIds[0], 'Policy ID should match');
        System.assertEquals(1, dto.policyTypes.size(), 'Should have 1 policy type');
        System.assertEquals(POLICY_TYPE_AUTO, dto.policyTypes[0], 'Policy type should match');
        System.assertEquals(1, dto.supersededPolicyIds.size(), 'Should have 1 superseded policy ID');
    }
    
    @isTest
    static void testDtoBuilderAddMethods() {
        RI_ApplicantXrefCriteriaDto dto = new RI_ApplicantXrefCriteriaDto.Builder()
            .withAccountId(TEST_ACCOUNT_ID)
            .addPolicyId(TEST_POLICY_ID_1)
            .addPolicyId(TEST_POLICY_ID_2)
            .addPolicyType(POLICY_TYPE_AUTO)
            .addPolicyType(POLICY_TYPE_HOME)
            .addSupersededPolicyId(TEST_POLICY_ID_3)
            .build();
        
        System.assertEquals(2, dto.policyIds.size(), 'Should have 2 policy IDs');
        System.assertEquals(2, dto.policyTypes.size(), 'Should have 2 policy types');
        System.assertEquals(1, dto.supersededPolicyIds.size(), 'Should have 1 superseded policy ID');
    }
    
    @isTest
    static void testDtoBuilderWithNullValues() {
        RI_ApplicantXrefCriteriaDto dto = new RI_ApplicantXrefCriteriaDto.Builder()
            .withAccountId(TEST_ACCOUNT_ID)
            .withPolicyIds(null)
            .withPolicyTypes(null)
            .withSupersededPolicyIds(null)
            .addPolicyId(null)
            .addPolicyId('')
            .build();
        
        System.assertNotEquals(null, dto.policyIds, 'PolicyIds should not be null');
        System.assertEquals(0, dto.policyIds.size(), 'PolicyIds should be empty');
    }
    
    @isTest
    static void testGenerateXrefKey() {
        RI_ApplicantXrefCriteriaDto dto = new RI_ApplicantXrefCriteriaDto.Builder()
            .withAccountId(TEST_ACCOUNT_ID)
            .build();
        
        String xrefKey = dto.generateXrefKey(POLICY_TYPE_AUTO);
        System.assertEquals(TEST_ACCOUNT_ID + '_' + POLICY_TYPE_AUTO, xrefKey, 'Xref key should match');
        
        // Test with null values
        System.assertEquals(null, dto.generateXrefKey(null), 'Should return null for null policy type');
        System.assertEquals(null, dto.generateXrefKey(''), 'Should return null for blank policy type');
        
        dto.accountId = null;
        System.assertEquals(null, dto.generateXrefKey(POLICY_TYPE_AUTO), 'Should return null for null account ID');
    }
    
    @isTest
    static void testIsValidForCreate() {
        // Valid criteria
        RI_ApplicantXrefCriteriaDto validDto = new RI_ApplicantXrefCriteriaDto.Builder()
            .withAccountId(TEST_ACCOUNT_ID)
            .addPolicyId(TEST_POLICY_ID_1)
            .addPolicyType(POLICY_TYPE_AUTO)
            .build();
        System.assertEquals(true, validDto.isValidForCreate(), 'Should be valid for create');
        
        // Invalid - missing account ID
        RI_ApplicantXrefCriteriaDto invalidDto1 = new RI_ApplicantXrefCriteriaDto.Builder()
            .addPolicyId(TEST_POLICY_ID_1)
            .addPolicyType(POLICY_TYPE_AUTO)
            .build();
        System.assertEquals(false, invalidDto1.isValidForCreate(), 'Should be invalid without account ID');
        
        // Invalid - missing policy IDs
        RI_ApplicantXrefCriteriaDto invalidDto2 = new RI_ApplicantXrefCriteriaDto.Builder()
            .withAccountId(TEST_ACCOUNT_ID)
            .addPolicyType(POLICY_TYPE_AUTO)
            .build();
        System.assertEquals(false, invalidDto2.isValidForCreate(), 'Should be invalid without policy IDs');
        
        // Invalid - missing policy types
        RI_ApplicantXrefCriteriaDto invalidDto3 = new RI_ApplicantXrefCriteriaDto.Builder()
            .withAccountId(TEST_ACCOUNT_ID)
            .addPolicyId(TEST_POLICY_ID_1)
            .build();
        System.assertEquals(false, invalidDto3.isValidForCreate(), 'Should be invalid without policy types');
    }
    
    @isTest
    static void testIsValidForFetch() {
        // Valid criteria
        RI_ApplicantXrefCriteriaDto validDto = new RI_ApplicantXrefCriteriaDto.Builder()
            .withAccountId(TEST_ACCOUNT_ID)
            .addPolicyType(POLICY_TYPE_AUTO)
            .build();
        System.assertEquals(true, validDto.isValidForFetch(), 'Should be valid for fetch');
        
        // Invalid - missing account ID
        RI_ApplicantXrefCriteriaDto invalidDto = new RI_ApplicantXrefCriteriaDto.Builder()
            .addPolicyType(POLICY_TYPE_AUTO)
            .build();
        System.assertEquals(false, invalidDto.isValidForFetch(), 'Should be invalid without account ID');
    }
    
    // ============ SERVICE SINGLETON TESTS ============
    
    @isTest
    static void testSingletonInstance() {
        RI_ApplicantXrefCriteriaService instance1 = RI_ApplicantXrefCriteriaService.getInstance();
        RI_ApplicantXrefCriteriaService instance2 = RI_ApplicantXrefCriteriaService.getInstance();
        
        System.assertEquals(instance1, instance2, 'Singleton should return same instance');
    }
    
    // ============ OPERATION RESULT TESTS ============
    
    @isTest
    static void testOperationResultDefaults() {
        RI_ApplicantXrefCriteriaService.OperationResult result = 
            new RI_ApplicantXrefCriteriaService.OperationResult();
        
        System.assertEquals(false, result.success, 'Default success should be false');
        System.assertNotEquals(null, result.records, 'Records list should be initialized');
        System.assertEquals(0, result.records.size(), 'Records list should be empty');
    }
    
    // ============ UPSERT TESTS ============
    
    @isTest
    static void testUpsertXrefCriteriaCreateNew() {
        // First upsert should CREATE
        RI_ApplicantXrefCriteriaDto criteria = new RI_ApplicantXrefCriteriaDto.Builder()
            .withAccountId(TEST_ACCOUNT_ID)
            .addPolicyId(TEST_POLICY_ID_1)
            .addPolicyType(POLICY_TYPE_AUTO)
            .build();
        
        Test.startTest();
        RI_ApplicantXrefCriteriaService.OperationResult result = 
            RI_ApplicantXrefCriteriaService.getInstance().upsertXrefCriteria(criteria);
        Test.stopTest();
        
        System.assertEquals(true, result.success, 'Upsert should succeed: ' + result.message);
        System.assertNotEquals(null, result.xrefId, 'Xref ID should be set');
        System.assert(result.message.contains('Created'), 'Message should indicate creation: ' + result.message);
        System.assertEquals(TEST_ACCOUNT_ID, result.record.Account_Id__c, 'Account ID should match');
        System.assertEquals(TEST_POLICY_ID_1, result.record.Policy_Ids__c, 'Policy ID should match');
    }
    
    @isTest
    static void testUpsertXrefCriteriaPatchWithSuperseding() {
        // First create a record
        RI_ApplicantXrefCriteriaDto createCriteria = new RI_ApplicantXrefCriteriaDto.Builder()
            .withAccountId(TEST_ACCOUNT_ID)
            .addPolicyId(TEST_POLICY_ID_1)
            .addPolicyType(POLICY_TYPE_AUTO)
            .build();
        
        RI_ApplicantXrefCriteriaService.getInstance().upsertXrefCriteria(createCriteria);
        
        // Second upsert with superseding policy should PATCH
        RI_ApplicantXrefCriteriaDto patchCriteria = new RI_ApplicantXrefCriteriaDto.Builder()
            .withAccountId(TEST_ACCOUNT_ID)
            .addPolicyId(TEST_POLICY_ID_2)
            .addPolicyType(POLICY_TYPE_AUTO)
            .addSupersededPolicyId(TEST_POLICY_ID_1)
            .build();
        
        Test.startTest();
        RI_ApplicantXrefCriteriaService.OperationResult result = 
            RI_ApplicantXrefCriteriaService.getInstance().upsertXrefCriteria(patchCriteria);
        Test.stopTest();
        
        System.assertEquals(true, result.success, 'Upsert should succeed: ' + result.message);
        System.assert(result.message.contains('Patched') || result.message.contains('patched'), 
            'Message should indicate patch: ' + result.message);
        System.assert(result.record.Policy_Ids__c.contains(TEST_POLICY_ID_1), 'Should contain original policy ID');
        System.assert(result.record.Policy_Ids__c.contains(TEST_POLICY_ID_2), 'Should contain new policy ID');
        System.assertEquals(TEST_POLICY_ID_1, result.record.Superseded_Policy_Ids__c, 'Should have superseded policy');
    }
    
    @isTest
    static void testUpsertXrefCriteriaNoActionSameData() {
        // First create a record
        RI_ApplicantXrefCriteriaDto criteria = new RI_ApplicantXrefCriteriaDto.Builder()
            .withAccountId(TEST_ACCOUNT_ID)
            .addPolicyId(TEST_POLICY_ID_1)
            .addPolicyType(POLICY_TYPE_AUTO)
            .build();
        
        RI_ApplicantXrefCriteriaService.OperationResult createResult = 
            RI_ApplicantXrefCriteriaService.getInstance().upsertXrefCriteria(criteria);
        
        // Second upsert with SAME data should return existing (no action)
        Test.startTest();
        RI_ApplicantXrefCriteriaService.OperationResult result = 
            RI_ApplicantXrefCriteriaService.getInstance().upsertXrefCriteria(criteria);
        Test.stopTest();
        
        System.assertEquals(true, result.success, 'Upsert should succeed');
        System.assertEquals(createResult.xrefId, result.xrefId, 'Should return same xref ID');
        System.assert(result.message.contains('already exists'), 'Message should indicate no action: ' + result.message);
    }
    
    @isTest
    static void testUpsertXrefCriteriaPatchAddNewPolicyId() {
        // First create a record
        RI_ApplicantXrefCriteriaDto createCriteria = new RI_ApplicantXrefCriteriaDto.Builder()
            .withAccountId(TEST_ACCOUNT_ID)
            .addPolicyId(TEST_POLICY_ID_1)
            .addPolicyType(POLICY_TYPE_AUTO)
            .build();
        
        RI_ApplicantXrefCriteriaService.getInstance().upsertXrefCriteria(createCriteria);
        
        // Second upsert with different policy ID (no superseding) should PATCH
        RI_ApplicantXrefCriteriaDto patchCriteria = new RI_ApplicantXrefCriteriaDto.Builder()
            .withAccountId(TEST_ACCOUNT_ID)
            .addPolicyId(TEST_POLICY_ID_2)  // Different policy ID
            .addPolicyType(POLICY_TYPE_AUTO)
            .build();
        
        Test.startTest();
        RI_ApplicantXrefCriteriaService.OperationResult result = 
            RI_ApplicantXrefCriteriaService.getInstance().upsertXrefCriteria(patchCriteria);
        Test.stopTest();
        
        System.assertEquals(true, result.success, 'Upsert should succeed: ' + result.message);
        System.assert(result.record.Policy_Ids__c.contains(TEST_POLICY_ID_1), 'Should contain original policy ID');
        System.assert(result.record.Policy_Ids__c.contains(TEST_POLICY_ID_2), 'Should contain new policy ID');
    }
    
    @isTest
    static void testUpsertXrefCriteriaMultiplePolicyTypes() {
        // Upsert with multiple policy types should create multiple records
        RI_ApplicantXrefCriteriaDto criteria = new RI_ApplicantXrefCriteriaDto.Builder()
            .withAccountId(TEST_ACCOUNT_ID)
            .addPolicyId(TEST_POLICY_ID_1)
            .addPolicyType(POLICY_TYPE_AUTO)
            .addPolicyType(POLICY_TYPE_HOME)
            .build();
        
        Test.startTest();
        RI_ApplicantXrefCriteriaService.OperationResult result = 
            RI_ApplicantXrefCriteriaService.getInstance().upsertXrefCriteria(criteria);
        Test.stopTest();
        
        System.assertEquals(true, result.success, 'Upsert should succeed: ' + result.message);
        System.assertEquals(2, result.records.size(), 'Should create 2 records for 2 policy types');
    }
    
    @isTest
    static void testUpsertXrefCriteriaInvalidCriteria() {
        // Null criteria
        RI_ApplicantXrefCriteriaService.OperationResult result1 = 
            RI_ApplicantXrefCriteriaService.getInstance().upsertXrefCriteria(null);
        System.assertEquals(false, result1.success, 'Should fail with null criteria');
        
        // Empty criteria
        RI_ApplicantXrefCriteriaDto emptyCriteria = new RI_ApplicantXrefCriteriaDto();
        RI_ApplicantXrefCriteriaService.OperationResult result2 = 
            RI_ApplicantXrefCriteriaService.getInstance().upsertXrefCriteria(emptyCriteria);
        System.assertEquals(false, result2.success, 'Should fail with empty criteria');
    }
    
    @isTest
    static void testUpsertXrefCriteriaMixedCreateAndPatch() {
        // First create a record for AUTO
        RI_ApplicantXrefCriteriaDto createCriteria = new RI_ApplicantXrefCriteriaDto.Builder()
            .withAccountId(TEST_ACCOUNT_ID)
            .addPolicyId(TEST_POLICY_ID_1)
            .addPolicyType(POLICY_TYPE_AUTO)
            .build();
        
        RI_ApplicantXrefCriteriaService.getInstance().upsertXrefCriteria(createCriteria);
        
        // Upsert with both AUTO (existing) and HOME (new) - should patch AUTO and create HOME
        RI_ApplicantXrefCriteriaDto mixedCriteria = new RI_ApplicantXrefCriteriaDto.Builder()
            .withAccountId(TEST_ACCOUNT_ID)
            .addPolicyId(TEST_POLICY_ID_2)
            .addPolicyType(POLICY_TYPE_AUTO)
            .addPolicyType(POLICY_TYPE_HOME)
            .build();
        
        Test.startTest();
        RI_ApplicantXrefCriteriaService.OperationResult result = 
            RI_ApplicantXrefCriteriaService.getInstance().upsertXrefCriteria(mixedCriteria);
        Test.stopTest();
        
        System.assertEquals(true, result.success, 'Upsert should succeed: ' + result.message);
        // Should have patched AUTO and created HOME
        System.assertEquals(2, result.records.size(), 'Should have 2 records in result');
    }
    
    // ============ SUPERSEDED POLICY UTILITY TESTS ============
    
    /**
     * @description Helper method to create a test Personal Lines policy using RI_TestUtility pattern
     * @param accountId The Account ID to associate with the policy
     * @param policyType The policy type to set on the policy
     * @return VRNA__Policy__c The created test policy (not inserted)
     */
    private static VRNA__Policy__c createTestPolicyPL(Id accountId, String policyType) {
        VRNA__Policy__c policy = RI_TestUtility.createPolicy(accountId, 'New', false);
        policy.VRNA__Policy_Type__c = policyType;
        return policy;
    }
    
    /**
     * @description Helper method to create a test Commercial Lines policy using RI_TestUtility pattern
     * @param accountId The Account ID to associate with the policy
     * @param policyType The policy type to set on the policy
     * @return VRNA__Policy__c The created test policy (not inserted)
     */
    private static VRNA__Policy__c createTestPolicyCL(Id accountId, String policyType) {
        VRNA__Policy__c policy = RI_TestUtility.createPolicyCL(accountId, 'New', false);
        policy.VRNA__Policy_Type__c = policyType;
        return policy;
    }
    
    @isTest
    static void testGetSupersededPolicyIdsNullInput() {
        Test.startTest();
        List<String> result = RI_ApplicantXrefCriteriaService.getSupersededPolicyIds(null, null, null);
        Test.stopTest();
        
        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(0, result.size(), 'Result should be empty for null input');
    }
    
    @isTest
    static void testGetSupersededPolicyIdsWithRealPolicies() {
        // Create test Account
        Account testAccount = new Account(Name = 'Test Account for Superseding');
        insert testAccount;
        
        // Create the superseding (new) policy first
        VRNA__Policy__c newPolicy = createTestPolicyPL(testAccount.Id, 'Homeowners');
        insert newPolicy;
        
        // Create old policies that are superseded by the new policy
        VRNA__Policy__c oldPolicy1 = createTestPolicyPL(testAccount.Id, 'Homeowners');
        oldPolicy1.VRNA__Superseded_By__c = newPolicy.Id;
        
        VRNA__Policy__c oldPolicy2 = createTestPolicyPL(testAccount.Id, 'Homeowners');
        oldPolicy2.VRNA__Superseded_By__c = newPolicy.Id;
        
        insert new List<VRNA__Policy__c>{ oldPolicy1, oldPolicy2 };
        
        Test.startTest();
        // Use 3-param version with null filters to get all superseded policies
        List<String> result = RI_ApplicantXrefCriteriaService.getSupersededPolicyIds(newPolicy.Id, null, null);
        Test.stopTest();
        
        System.assertEquals(2, result.size(), 'Should find 2 superseded policies');
        System.assert(result.contains(oldPolicy1.Id), 'Should contain oldPolicy1');
        System.assert(result.contains(oldPolicy2.Id), 'Should contain oldPolicy2');
    }
    
    @isTest
    static void testGetSupersededPolicyIdsWithAccountFilter() {
        // Create test Accounts
        Account testAccount1 = new Account(Name = 'Test Account 1');
        Account testAccount2 = new Account(Name = 'Test Account 2');
        insert new List<Account>{ testAccount1, testAccount2 };
        
        // Create the superseding (new) policy
        VRNA__Policy__c newPolicy = createTestPolicyPL(testAccount1.Id, 'Homeowners');
        insert newPolicy;
        
        // Create old policy for Account 1
        VRNA__Policy__c oldPolicyAccount1 = createTestPolicyPL(testAccount1.Id, 'Homeowners');
        oldPolicyAccount1.VRNA__Superseded_By__c = newPolicy.Id;
        
        // Create old policy for Account 2 (should be filtered out)
        VRNA__Policy__c oldPolicyAccount2 = createTestPolicyPL(testAccount2.Id, 'Homeowners');
        oldPolicyAccount2.VRNA__Superseded_By__c = newPolicy.Id;
        
        insert new List<VRNA__Policy__c>{ oldPolicyAccount1, oldPolicyAccount2 };
        
        Test.startTest();
        // Filter by Account 1 only
        List<String> result = RI_ApplicantXrefCriteriaService.getSupersededPolicyIds(
            newPolicy.Id, 
            testAccount1.Id, 
            null
        );
        Test.stopTest();
        
        System.assertEquals(1, result.size(), 'Should find 1 superseded policy for Account 1');
        System.assert(result.contains(oldPolicyAccount1.Id), 'Should contain oldPolicyAccount1');
        System.assert(!result.contains(oldPolicyAccount2.Id), 'Should NOT contain oldPolicyAccount2');
    }
    
    @isTest
    static void testGetSupersededPolicyIdsWithPolicyTypeFilter() {
        // Create test Account
        Account testAccount = new Account(Name = 'Test Account');
        insert testAccount;
        
        // Create the superseding (new) policy
        VRNA__Policy__c newPolicy = createTestPolicyPL(testAccount.Id, 'Homeowners');
        insert newPolicy;
        
        // Create old policy with Homeowners type
        VRNA__Policy__c oldPolicyHome = createTestPolicyPL(testAccount.Id, 'Homeowners');
        oldPolicyHome.VRNA__Superseded_By__c = newPolicy.Id;
        
        // Create old policy with General Liability type (should be filtered out)
        VRNA__Policy__c oldPolicyGL = createTestPolicyCL(testAccount.Id, 'General Liability');
        oldPolicyGL.VRNA__Superseded_By__c = newPolicy.Id;
        
        insert new List<VRNA__Policy__c>{ oldPolicyHome, oldPolicyGL };
        
        Test.startTest();
        // Filter by Homeowners type only
        List<String> result = RI_ApplicantXrefCriteriaService.getSupersededPolicyIds(
            newPolicy.Id, 
            null, 
            'Homeowners'
        );
        Test.stopTest();
        
        System.assertEquals(1, result.size(), 'Should find 1 superseded policy of type Homeowners');
        System.assert(result.contains(oldPolicyHome.Id), 'Should contain oldPolicyHome');
        System.assert(!result.contains(oldPolicyGL.Id), 'Should NOT contain oldPolicyGL');
    }
    
    @isTest
    static void testGetSupersededPolicyIdsWithBothFilters() {
        // Create test Accounts
        Account testAccount1 = new Account(Name = 'Test Account 1');
        Account testAccount2 = new Account(Name = 'Test Account 2');
        insert new List<Account>{ testAccount1, testAccount2 };
        
        // Create the superseding (new) policy
        VRNA__Policy__c newPolicy = createTestPolicyPL(testAccount1.Id, 'Homeowners');
        insert newPolicy;
        
        // Create old policy - Account1 + Homeowners (should match)
        VRNA__Policy__c oldPolicyMatch = createTestPolicyPL(testAccount1.Id, 'Homeowners');
        oldPolicyMatch.VRNA__Superseded_By__c = newPolicy.Id;
        
        // Create old policy - Account1 + General Liability (wrong type)
        VRNA__Policy__c oldPolicyWrongType = createTestPolicyCL(testAccount1.Id, 'General Liability');
        oldPolicyWrongType.VRNA__Superseded_By__c = newPolicy.Id;
        
        // Create old policy - Account2 + Homeowners (wrong account)
        VRNA__Policy__c oldPolicyWrongAccount = createTestPolicyPL(testAccount2.Id, 'Homeowners');
        oldPolicyWrongAccount.VRNA__Superseded_By__c = newPolicy.Id;
        
        insert new List<VRNA__Policy__c>{ oldPolicyMatch, oldPolicyWrongType, oldPolicyWrongAccount };
        
        Test.startTest();
        // Filter by Account 1 AND Homeowners
        List<String> result = RI_ApplicantXrefCriteriaService.getSupersededPolicyIds(
            newPolicy.Id, 
            testAccount1.Id, 
            'Homeowners'
        );
        Test.stopTest();
        
        System.assertEquals(1, result.size(), 'Should find exactly 1 matching policy');
        System.assert(result.contains(oldPolicyMatch.Id), 'Should contain the matching policy');
    }
    
    @isTest
    static void testGetSupersededPolicyIdsNoMatches() {
        // Create test Account
        Account testAccount = new Account(Name = 'Test Account');
        insert testAccount;
        
        // Create a policy with no superseded policies
        VRNA__Policy__c newPolicy = createTestPolicyPL(testAccount.Id, 'Homeowners');
        insert newPolicy;
        
        Test.startTest();
        List<String> result = RI_ApplicantXrefCriteriaService.getSupersededPolicyIds(newPolicy.Id, null, null);
        Test.stopTest();
        
        System.assertEquals(0, result.size(), 'Should find no superseded policies');
    }
}
