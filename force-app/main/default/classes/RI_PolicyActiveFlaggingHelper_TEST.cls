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

        // Create test account using utility method
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        testAccount.ShippingStateCode = 'CA';
        insert testAccount;
        testData.put('account', testAccount);

        // Get record types
        Map<String, RecordType> recordTypes = new Map<String, RecordType>();
        for (RecordType rt : [SELECT Id, Name FROM RecordType WHERE SObjectType = 'VRNA__Policy__c']) {
            recordTypes.put(rt.Name, rt);
        }

        // Create test policies with different scenarios
        List<VRNA__Policy__c> policies = new List<VRNA__Policy__c>();

        // Active policy - Written record type, New status, current date in range
        VRNA__Policy__c policy1 = RI_TestUtility.createPolicy(testAccount.Id, null, false);
        policy1.Name = 'Test Policy 1';
        policy1.RecordTypeId = recordTypes.get('Written PL').Id;
        policy1.VRNA__Status__c = 'New';
        policy1.VRNA__Effective_Date__c = Date.today().addDays(-30);
        policy1.VRNA__Expiration_Date__c = Date.today().addDays(335);
        policy1.CCV_Policy__c = false;
        policies.add(policy1);

        // Active policy - Written record type, Renewal status, current date in range
        VRNA__Policy__c policy2 = RI_TestUtility.createPolicy(testAccount.Id, null, false);
        policy2.Name = 'Test Policy 2';
        policy2.RecordTypeId = recordTypes.get('Written PL').Id;
        policy2.VRNA__Status__c = 'Renewal';
        policy2.VRNA__Effective_Date__c = Date.today().addDays(-15);
        policy2.VRNA__Expiration_Date__c = Date.today().addDays(350);
        policy2.CCV_Policy__c = false;
        policies.add(policy2);

        // Inactive policy - Non-Written record type
        VRNA__Policy__c policy3 = RI_TestUtility.createPolicy(testAccount.Id, null, false);
        policy3.Name = 'Test Policy 3';
        policy3.RecordTypeId = recordTypes.get('Quote').Id;
        policy3.VRNA__Status__c = 'New';
        policy3.VRNA__Effective_Date__c = Date.today().addDays(-30);
        policy3.VRNA__Expiration_Date__c = Date.today().addDays(335);
        policy3.CCV_Policy__c = false;
        policies.add(policy3);

        // Inactive policy - Future effective date
        VRNA__Policy__c policy4 = RI_TestUtility.createPolicy(testAccount.Id, null, false);
        policy4.Name = 'Test Policy 4';
        policy4.RecordTypeId = recordTypes.get('Written PL').Id;
        policy4.VRNA__Status__c = 'New';
        policy4.VRNA__Effective_Date__c = Date.today().addDays(30);
        policy4.VRNA__Expiration_Date__c = Date.today().addDays(395);
        policy4.CCV_Policy__c = false;
        policies.add(policy4);

        // Inactive policy - Expired
        VRNA__Policy__c policy5 = RI_TestUtility.createPolicy(testAccount.Id, null, false);
        policy5.Name = 'Test Policy 5';
        policy5.RecordTypeId = recordTypes.get('Written PL').Id;
        policy5.VRNA__Status__c = 'New';
        policy5.VRNA__Effective_Date__c = Date.today().addDays(-395);
        policy5.VRNA__Expiration_Date__c = Date.today().addDays(-30);
        policy5.CCV_Policy__c = false;
        policies.add(policy5);

        // Inactive policy - CCV Policy
        VRNA__Policy__c policy6 = RI_TestUtility.createPolicy(testAccount.Id, null, false);
        policy6.Name = 'Test Policy 6';
        policy6.RecordTypeId = recordTypes.get('Written PL').Id;
        policy6.VRNA__Status__c = 'New';
        policy6.VRNA__Effective_Date__c = Date.today().addDays(-30);
        policy6.VRNA__Expiration_Date__c = Date.today().addDays(335);
        policy6.CCV_Policy__c = true;
        policies.add(policy6);

        // Inactive policy - Invalid status
        VRNA__Policy__c policy7 = RI_TestUtility.createPolicy(testAccount.Id, null, false);
        policy7.Name = 'Test Policy 7';
        policy7.RecordTypeId = recordTypes.get('Written PL').Id;
        policy7.VRNA__Status__c = 'Cancelled';
        policy7.VRNA__Effective_Date__c = Date.today().addDays(-30);
        policy7.VRNA__Expiration_Date__c = Date.today().addDays(335);
        policy7.CCV_Policy__c = false;
        policies.add(policy7);

        insert policies;
        testData.put('policies', policies);
        testData.put('recordTypes', recordTypes);

        return testData;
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
