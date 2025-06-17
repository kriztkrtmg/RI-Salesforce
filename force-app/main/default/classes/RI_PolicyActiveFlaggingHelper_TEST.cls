/**
 * @description Test class for RI_PolicyActiveFlaggingHelper that verifies the functionality of active policy flagging.
 * This class tests various scenarios for the Active_Policy__c field on VRNA__Policy__c object including:
 * - Active policies with valid status, current date range, and Written record type
 * - Inactive policies due to future dates, expired dates, CCV status, invalid status, or non-Written record type
 * - Bulk insert and update scenarios
 * - Field change scenarios that should and should not trigger active status updates
 * - Permission validation scenarios
 *
 * @author Sandeep Sigdel
 * @date 2025-06-15
 */
@isTest
private class RI_PolicyActiveFlaggingHelper_TEST {
    /**
     * @description Creates test data for all test methods
     * @return Map<String, Object> Map containing test data
     */
    private static Map<String, Object> setupTestData() {
        Map<String, Object> testData = new Map<String, Object>();

        // Create test account
        Account testAccount = createTestAccount();
        testData.put('account', testAccount);

        // Get record types
        Map<String, RecordType> recordTypes = getRecordTypes();
        testData.put('recordTypes', recordTypes);

        // Create test policies
        List<VRNA__Policy__c> policies = createTestPolicies(testAccount.Id, recordTypes);
        testData.put('policies', policies);

        return testData;
    }

    /**
     * @description Creates a test account
     * @return Account The created test account
     */
    private static Account createTestAccount() {
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        testAccount.ShippingStateCode = 'CA';
        insert testAccount;
        return testAccount;
    }

    /**
     * @description Gets record types for VRNA__Policy__c
     * @return Map<String, RecordType> Map of record type names to record types
     */
    private static Map<String, RecordType> getRecordTypes() {
        Map<String, RecordType> recordTypes = new Map<String, RecordType>();
        for (RecordType rt : [SELECT Id, Name FROM RecordType WHERE SObjectType = 'VRNA__Policy__c']) {
            recordTypes.put(rt.Name, rt);
        }
        return recordTypes;
    }

    /**
     * @description Creates test policies with different scenarios
     * @param accountId The ID of the account to associate with policies
     * @param recordTypes Map of record type names to record types
     * @return List<VRNA__Policy__c> List of created test policies
     */
    private static List<VRNA__Policy__c> createTestPolicies(Id accountId, Map<String, RecordType> recordTypes) {
        List<VRNA__Policy__c> policies = new List<VRNA__Policy__c>();

        // Active policies
        policies.add(createActivePolicy(accountId, recordTypes, 'Test Policy 1', 'New', -30, 335));
        policies.add(createActivePolicy(accountId, recordTypes, 'Test Policy 2', 'Renewal', -15, 350));

        // Inactive policies
        policies.add(createInactivePolicy(accountId, recordTypes, 'Test Policy 3', 'Quote', 'New', -30, 335, false));
        policies.add(
            createInactivePolicy(accountId, recordTypes, 'Test Policy 4', 'Written PL', 'New', 30, 395, false)
        );
        policies.add(
            createInactivePolicy(accountId, recordTypes, 'Test Policy 5', 'Written PL', 'New', -395, -30, false)
        );
        policies.add(
            createInactivePolicy(accountId, recordTypes, 'Test Policy 6', 'Written PL', 'New', -30, 335, true)
        );
        policies.add(
            createInactivePolicy(accountId, recordTypes, 'Test Policy 7', 'Written PL', 'Cancelled', -30, 335, false)
        );

        insert policies;
        return policies;
    }

    /**
     * @description Creates an active policy
     * @param accountId The ID of the account to associate with the policy
     * @param recordTypes Map of record type names to record types
     * @param name The name of the policy
     * @param status The status of the policy
     * @param effectiveDateOffset Days offset from today for effective date
     * @param expirationDateOffset Days offset from today for expiration date
     * @return VRNA__Policy__c The created policy
     */
    private static VRNA__Policy__c createActivePolicy(
        Id accountId,
        Map<String, RecordType> recordTypes,
        String name,
        String status,
        Integer effectiveDateOffset,
        Integer expirationDateOffset
    ) {
        VRNA__Policy__c policy = RI_TestUtility.createPolicy(accountId, null, false);
        policy.Name = name;
        policy.RecordTypeId = recordTypes.get('Written PL').Id;
        policy.VRNA__Status__c = status;
        policy.VRNA__Effective_Date__c = Date.today().addDays(effectiveDateOffset);
        policy.VRNA__Expiration_Date__c = Date.today().addDays(expirationDateOffset);
        policy.CCV_Policy__c = false;
        return policy;
    }

    /**
     * @description Creates an inactive policy
     * @param accountId The ID of the account to associate with the policy
     * @param recordTypes Map of record type names to record types
     * @param name The name of the policy
     * @param recordTypeName The record type name
     * @param status The status of the policy
     * @param effectiveDateOffset Days offset from today for effective date
     * @param expirationDateOffset Days offset from today for expiration date
     * @param isCCV Whether the policy is a CCV policy
     * @return VRNA__Policy__c The created policy
     */
    private static VRNA__Policy__c createInactivePolicy(
        Id accountId,
        Map<String, RecordType> recordTypes,
        String name,
        String recordTypeName,
        String status,
        Integer effectiveDateOffset,
        Integer expirationDateOffset,
        Boolean isCCV
    ) {
        VRNA__Policy__c policy = RI_TestUtility.createPolicy(accountId, null, false);
        policy.Name = name;
        policy.RecordTypeId = recordTypes.get(recordTypeName).Id;
        policy.VRNA__Status__c = status;
        policy.VRNA__Effective_Date__c = Date.today().addDays(effectiveDateOffset);
        policy.VRNA__Expiration_Date__c = Date.today().addDays(expirationDateOffset);
        policy.CCV_Policy__c = isCCV;
        return policy;
    }

    /**
     * @description Tests bulk insert scenario with multiple policies
     */
    @isTest
    static void testInsertBulk() {
        // Given
        Map<String, Object> testData = setupTestData();
        List<VRNA__Policy__c> policies = (List<VRNA__Policy__c>) testData.get('policies');

        // When
        Test.startTest();
        RI_PolicyActiveFlaggingHelper.evaluateActivePolicy(policies);
        Test.stopTest();

        // Then
        List<VRNA__Policy__c> updatedPolicies = [
            SELECT
                Id,
                Active_Policy__c,
                VRNA__Status__c,
                VRNA__Effective_Date__c,
                VRNA__Expiration_Date__c,
                CCV_Policy__c,
                RecordType.Name
            FROM VRNA__Policy__c
            WHERE Id IN :policies
        ];

        for (VRNA__Policy__c policy : updatedPolicies) {
            if (policy.Name == 'Test Policy 1' || policy.Name == 'Test Policy 2') {
                System.assertEquals(
                    true,
                    policy.Active_Policy__c,
                    'Policy should be active: ' + policy.Name + ' - Record Type: ' + policy.RecordType.Name
                );
            } else {
                System.assertEquals(
                    false,
                    policy.Active_Policy__c,
                    'Policy should be inactive: ' + policy.Name + ' - Record Type: ' + policy.RecordType.Name
                );
            }
        }
    }

    /**
     * @description Tests record type change from non-Written to Written
     */
    @isTest
    static void testUpdateRecordType() {
        // Given
        Map<String, Object> testData = setupTestData();
        List<VRNA__Policy__c> policies = (List<VRNA__Policy__c>) testData.get('policies');
        Map<String, RecordType> recordTypes = (Map<String, RecordType>) testData.get('recordTypes');
        VRNA__Policy__c policyToUpdate = policies[2]; // Test Policy 3 (Non-Written record type)

        // When
        Test.startTest();
        policyToUpdate.RecordTypeId = recordTypes.get('Written PL').Id;
        RI_PolicyActiveFlaggingHelper.evaluateActivePolicy(new List<VRNA__Policy__c>{ policyToUpdate });
        Test.stopTest();

        // Then
        VRNA__Policy__c updatedPolicy = [
            SELECT Id, Active_Policy__c, RecordType.Name
            FROM VRNA__Policy__c
            WHERE Id = :policyToUpdate.Id
        ];
        System.assertEquals(
            true,
            updatedPolicy.Active_Policy__c,
            'Policy should be active after record type update to Written PL'
        );
    }

    /**
     * @description Tests status change from invalid to valid status
     */
    @isTest
    static void testUpdateStatus() {
        // Given
        Map<String, Object> testData = setupTestData();
        List<VRNA__Policy__c> policies = (List<VRNA__Policy__c>) testData.get('policies');
        VRNA__Policy__c policyToUpdate = policies[6]; // Test Policy 7 (Invalid status)

        // When
        Test.startTest();
        policyToUpdate.VRNA__Status__c = 'New';
        RI_PolicyActiveFlaggingHelper.evaluateActivePolicy(new List<VRNA__Policy__c>{ policyToUpdate });
        Test.stopTest();

        // Then
        VRNA__Policy__c updatedPolicy = [
            SELECT Id, Active_Policy__c
            FROM VRNA__Policy__c
            WHERE Id = :policyToUpdate.Id
        ];
        System.assertEquals(true, updatedPolicy.Active_Policy__c, 'Policy should be active after status update');
    }

    /**
     * @description Tests date changes that affect active status
     */
    @isTest
    static void testUpdateDates() {
        // Given
        Map<String, Object> testData = setupTestData();
        List<VRNA__Policy__c> policies = (List<VRNA__Policy__c>) testData.get('policies');
        VRNA__Policy__c policyToUpdate = policies[3]; // Test Policy 4 (Future date)

        // When
        Test.startTest();
        policyToUpdate.VRNA__Effective_Date__c = Date.today().addDays(-15);
        RI_PolicyActiveFlaggingHelper.evaluateActivePolicy(new List<VRNA__Policy__c>{ policyToUpdate });
        Test.stopTest();

        // Then
        VRNA__Policy__c updatedPolicy = [
            SELECT Id, Active_Policy__c
            FROM VRNA__Policy__c
            WHERE Id = :policyToUpdate.Id
        ];
        System.assertEquals(true, updatedPolicy.Active_Policy__c, 'Policy should be active after date update');
    }

    /**
     * @description Tests CCV flag change
     */
    @isTest
    static void testUpdateCCV() {
        // Given
        Map<String, Object> testData = setupTestData();
        List<VRNA__Policy__c> policies = (List<VRNA__Policy__c>) testData.get('policies');
        VRNA__Policy__c policyToUpdate = policies[5]; // Test Policy 6 (CCV Policy)

        // When
        Test.startTest();
        policyToUpdate.CCV_Policy__c = false;
        RI_PolicyActiveFlaggingHelper.evaluateActivePolicy(new List<VRNA__Policy__c>{ policyToUpdate });
        Test.stopTest();

        // Then
        VRNA__Policy__c updatedPolicy = [
            SELECT Id, Active_Policy__c
            FROM VRNA__Policy__c
            WHERE Id = :policyToUpdate.Id
        ];
        System.assertEquals(true, updatedPolicy.Active_Policy__c, 'Policy should be active after CCV update');
    }

    /**
     * @description Tests that non-relevant field changes don't trigger active status update
     */
    @isTest
    static void testUpdateNoChanges() {
        // Given
        Map<String, Object> testData = setupTestData();
        List<VRNA__Policy__c> policies = (List<VRNA__Policy__c>) testData.get('policies');
        VRNA__Policy__c policyToUpdate = policies[0]; // Test Policy 1 (Active policy)
        Boolean originalActiveStatus = policyToUpdate.Active_Policy__c;

        // When
        Test.startTest();
        policyToUpdate.Name = 'Updated Name';
        RI_PolicyActiveFlaggingHelper.evaluateActivePolicy(new List<VRNA__Policy__c>{ policyToUpdate });
        Test.stopTest();

        // Then
        VRNA__Policy__c updatedPolicy = [
            SELECT Id, Active_Policy__c
            FROM VRNA__Policy__c
            WHERE Id = :policyToUpdate.Id
        ];
        System.assertEquals(
            originalActiveStatus,
            updatedPolicy.Active_Policy__c,
            'Active status should not change for non-relevant field update'
        );
    }

    /**
     * @description Tests multiple field changes that affect active status
     */
    @isTest
    static void testUpdateMultipleFields() {
        // Given
        Map<String, Object> testData = setupTestData();
        List<VRNA__Policy__c> policies = (List<VRNA__Policy__c>) testData.get('policies');
        Map<String, RecordType> recordTypes = (Map<String, RecordType>) testData.get('recordTypes');
        VRNA__Policy__c policyToUpdate = policies[6]; // Test Policy 7 (Invalid status)

        // When
        Test.startTest();
        policyToUpdate.VRNA__Status__c = 'New';
        policyToUpdate.VRNA__Effective_Date__c = Date.today().addDays(-15);
        policyToUpdate.VRNA__Expiration_Date__c = Date.today().addDays(350);
        policyToUpdate.RecordTypeId = recordTypes.get('Written PL').Id;
        RI_PolicyActiveFlaggingHelper.evaluateActivePolicy(new List<VRNA__Policy__c>{ policyToUpdate });
        Test.stopTest();

        // Then
        VRNA__Policy__c updatedPolicy = [
            SELECT Id, Active_Policy__c
            FROM VRNA__Policy__c
            WHERE Id = :policyToUpdate.Id
        ];
        System.assertEquals(
            true,
            updatedPolicy.Active_Policy__c,
            'Policy should be active after multiple field updates'
        );
    }

    /**
     * @description Tests permission validation with insufficient object-level permissions
     */
    @isTest
    static void testInsufficientObjectPermissions() {
        // Given
        Map<String, Object> testData = setupTestData();
        List<VRNA__Policy__c> policies = (List<VRNA__Policy__c>) testData.get('policies');

        // Create user with limited permissions
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User'];
        User limitedUser = new User(
            Alias = 'standt',
            Email = 'standarduser@testorg.com',
            EmailEncodingKey = 'UTF-8',
            LastName = 'Testing',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            ProfileId = p.Id,
            TimeZoneSidKey = 'America/Los_Angeles',
            UserName = 'standarduser@testorg.com'
        );
        insert limitedUser;

        // When/Then
        System.runAs(limitedUser) {
            Test.startTest();
            try {
                RI_PolicyActiveFlaggingHelper.evaluateActivePolicy(policies);
                System.assert(false, 'Should have thrown an exception for insufficient permissions');
            } catch (AuraHandledException e) {
                System.assertEquals(
                    'Insufficient permissions to update policies',
                    e.getMessage(),
                    'Should throw correct error message'
                );
            }
            Test.stopTest();
        }
    }

    /**
     * @description Tests permission validation with insufficient field-level permissions
     */
    @isTest
    static void testInsufficientFieldPermissions() {
        // Given
        Map<String, Object> testData = setupTestData();
        List<VRNA__Policy__c> policies = (List<VRNA__Policy__c>) testData.get('policies');

        // Create user with limited permissions
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User'];
        User limitedUser = new User(
            Alias = 'standt',
            Email = 'standarduser@testorg.com',
            EmailEncodingKey = 'UTF-8',
            LastName = 'Testing',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            ProfileId = p.Id,
            TimeZoneSidKey = 'America/Los_Angeles',
            UserName = 'standarduser@testorg.com'
        );
        insert limitedUser;

        // When/Then
        System.runAs(limitedUser) {
            Test.startTest();
            try {
                RI_PolicyActiveFlaggingHelper.evaluateActivePolicy(policies);
                System.assert(false, 'Should have thrown an exception for insufficient permissions');
            } catch (AuraHandledException e) {
                System.assertEquals(
                    'Insufficient field-level permissions',
                    e.getMessage(),
                    'Should throw correct error message'
                );
            }
            Test.stopTest();
        }
    }

    /**
     * @description Tests empty list handling
     */
    @isTest
    static void testEmptyList() {
        // Given
        List<VRNA__Policy__c> emptyList = new List<VRNA__Policy__c>();

        // When
        Test.startTest();
        RI_PolicyActiveFlaggingHelper.evaluateActivePolicy(emptyList);
        Test.stopTest();

        // Then
        System.assertEquals(0, emptyList.size(), 'List should remain empty after evaluation');
        System.assertNotEquals(null, emptyList, 'List should not be null after evaluation');
    }

    /**
     * @description Tests null list handling
     */
    @isTest
    static void testNullList() {
        // Given
        List<VRNA__Policy__c> nullList = null;

        // When
        Test.startTest();
        RI_PolicyActiveFlaggingHelper.evaluateActivePolicy(nullList);
        Test.stopTest();

        // Then
        System.assertEquals(null, nullList, 'List should remain null after evaluation');
    }

    /**
     * @description Tests that active policy becomes inactive when relevant fields change and criteria are not met
     */
    @isTest
    static void testActiveToInactive() {
        // Given
        Map<String, Object> testData = setupTestData();
        List<VRNA__Policy__c> policies = (List<VRNA__Policy__c>) testData.get('policies');
        VRNA__Policy__c policyToUpdate = policies[0]; // Test Policy 1 (Active policy)

        // Verify initial state is active
        System.assertEquals(true, policyToUpdate.Active_Policy__c, 'Policy should be active initially');

        // When - Change status to invalid status
        Test.startTest();
        policyToUpdate.VRNA__Status__c = 'Cancelled';
        RI_PolicyActiveFlaggingHelper.evaluateActivePolicy(new List<VRNA__Policy__c>{ policyToUpdate });
        Test.stopTest();

        // Then
        VRNA__Policy__c updatedPolicy = [
            SELECT Id, Active_Policy__c, VRNA__Status__c
            FROM VRNA__Policy__c
            WHERE Id = :policyToUpdate.Id
        ];
        System.assertEquals(
            false,
            updatedPolicy.Active_Policy__c,
            'Policy should become inactive after status change to invalid status'
        );
        System.assertEquals('Cancelled', updatedPolicy.VRNA__Status__c, 'Status should be updated to Cancelled');
    }

    /**
     * @description Tests that active policy becomes inactive when expiration date is in the past
     */
    @isTest
    static void testActiveToInactiveExpired() {
        // Given
        Map<String, Object> testData = setupTestData();
        List<VRNA__Policy__c> policies = (List<VRNA__Policy__c>) testData.get('policies');
        VRNA__Policy__c policyToUpdate = policies[0]; // Test Policy 1 (Active policy)

        // Verify initial state is active
        System.assertEquals(true, policyToUpdate.Active_Policy__c, 'Policy should be active initially');

        // When - Change expiration date to past date
        Test.startTest();
        policyToUpdate.VRNA__Expiration_Date__c = Date.today().addDays(-1);
        RI_PolicyActiveFlaggingHelper.evaluateActivePolicy(new List<VRNA__Policy__c>{ policyToUpdate });
        Test.stopTest();

        // Then
        VRNA__Policy__c updatedPolicy = [
            SELECT Id, Active_Policy__c, VRNA__Expiration_Date__c
            FROM VRNA__Policy__c
            WHERE Id = :policyToUpdate.Id
        ];
        System.assertEquals(
            false,
            updatedPolicy.Active_Policy__c,
            'Policy should become inactive after expiration date change to past date'
        );
        System.assertEquals(
            Date.today().addDays(-1),
            updatedPolicy.VRNA__Expiration_Date__c,
            'Expiration date should be updated to past date'
        );
    }

    /**
     * @description Tests that active policy becomes inactive when CCV flag is set to true
     */
    @isTest
    static void testActiveToInactiveCCV() {
        // Given
        Map<String, Object> testData = setupTestData();
        List<VRNA__Policy__c> policies = (List<VRNA__Policy__c>) testData.get('policies');
        VRNA__Policy__c policyToUpdate = policies[0]; // Test Policy 1 (Active policy)

        // Verify initial state is active
        System.assertEquals(true, policyToUpdate.Active_Policy__c, 'Policy should be active initially');

        // When - Set CCV flag to true
        Test.startTest();
        policyToUpdate.CCV_Policy__c = true;
        RI_PolicyActiveFlaggingHelper.evaluateActivePolicy(new List<VRNA__Policy__c>{ policyToUpdate });
        Test.stopTest();

        // Then
        VRNA__Policy__c updatedPolicy = [
            SELECT Id, Active_Policy__c, CCV_Policy__c
            FROM VRNA__Policy__c
            WHERE Id = :policyToUpdate.Id
        ];
        System.assertEquals(
            false,
            updatedPolicy.Active_Policy__c,
            'Policy should become inactive after CCV flag is set to true'
        );
        System.assertEquals(true, updatedPolicy.CCV_Policy__c, 'CCV flag should be set to true');
    }
}
