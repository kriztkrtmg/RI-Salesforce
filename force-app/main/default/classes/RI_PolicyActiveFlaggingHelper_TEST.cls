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

        // Create test policies with different scenarios
        List<VRNA__Policy__c> policies = new List<VRNA__Policy__c>();

        // Active policy - New status, current date in range
        VRNA__Policy__c policy1 = RI_TestUtility.createPolicy(testAccount.Id, null, false);
        policy1.Name = 'Test Policy 1';
        policy1.VRNA__Status__c = 'New';
        policy1.VRNA__Effective_Date__c = Date.today().addDays(-30);
        policy1.VRNA__Expiration_Date__c = Date.today().addDays(335);
        policy1.CCV_Policy__c = false;
        policies.add(policy1);

        // Active policy - Renewal status, current date in range
        VRNA__Policy__c policy2 = RI_TestUtility.createPolicy(testAccount.Id, null, false);
        policy2.Name = 'Test Policy 2';
        policy2.VRNA__Status__c = 'Renewal';
        policy2.VRNA__Effective_Date__c = Date.today().addDays(-15);
        policy2.VRNA__Expiration_Date__c = Date.today().addDays(350);
        policy2.CCV_Policy__c = false;
        policies.add(policy2);

        // Inactive policy - Future effective date
        VRNA__Policy__c policy3 = RI_TestUtility.createPolicy(testAccount.Id, null, false);
        policy3.Name = 'Test Policy 3';
        policy3.VRNA__Status__c = 'New';
        policy3.VRNA__Effective_Date__c = Date.today().addDays(30);
        policy3.VRNA__Expiration_Date__c = Date.today().addDays(395);
        policy3.CCV_Policy__c = false;
        policies.add(policy3);

        // Inactive policy - Expired
        VRNA__Policy__c policy4 = RI_TestUtility.createPolicy(testAccount.Id, null, false);
        policy4.Name = 'Test Policy 4';
        policy4.VRNA__Status__c = 'New';
        policy4.VRNA__Effective_Date__c = Date.today().addDays(-395);
        policy4.VRNA__Expiration_Date__c = Date.today().addDays(-30);
        policy4.CCV_Policy__c = false;
        policies.add(policy4);

        // Inactive policy - CCV Policy
        VRNA__Policy__c policy5 = RI_TestUtility.createPolicy(testAccount.Id, null, false);
        policy5.Name = 'Test Policy 5';
        policy5.VRNA__Status__c = 'New';
        policy5.VRNA__Effective_Date__c = Date.today().addDays(-30);
        policy5.VRNA__Expiration_Date__c = Date.today().addDays(335);
        policy5.CCV_Policy__c = true;
        policies.add(policy5);

        // Inactive policy - Invalid status
        VRNA__Policy__c policy6 = RI_TestUtility.createPolicy(testAccount.Id, null, false);
        policy6.Name = 'Test Policy 6';
        policy6.VRNA__Status__c = 'Cancelled';
        policy6.VRNA__Effective_Date__c = Date.today().addDays(-30);
        policy6.VRNA__Expiration_Date__c = Date.today().addDays(335);
        policy6.CCV_Policy__c = false;
        policies.add(policy6);

        insert policies;
        testData.put('policies', policies);

        return testData;
    }

    /**
     * @description Tests the insert scenario with bulk records
     */
    @isTest
    static void testInsertBulk() {
        // Setup
        Map<String, Object> testData = setupTestData();
        List<VRNA__Policy__c> policies = (List<VRNA__Policy__c>) testData.get('policies');

        // Verify results
        List<VRNA__Policy__c> insertedPolicies = [
            SELECT
                Id,
                Active_Policy__c,
                VRNA__Status__c,
                VRNA__Effective_Date__c,
                VRNA__Expiration_Date__c,
                CCV_Policy__c
            FROM VRNA__Policy__c
            WHERE Id IN :policies
        ];

        // Assert active policies
        for (VRNA__Policy__c policy : insertedPolicies) {
            if (policy.Name == 'Test Policy 1' || policy.Name == 'Test Policy 2') {
                System.assertEquals(true, policy.Active_Policy__c, 'Policy should be active: ' + policy.Name);
            } else {
                System.assertEquals(false, policy.Active_Policy__c, 'Policy should be inactive: ' + policy.Name);
            }
        }
    }

    /**
     * @description Tests the update scenario with status change
     */
    @isTest
    static void testUpdateStatus() {
        // Setup
        Map<String, Object> testData = setupTestData();
        List<VRNA__Policy__c> policies = (List<VRNA__Policy__c>) testData.get('policies');

        // Update status to make inactive policy active
        VRNA__Policy__c policyToUpdate = policies[5]; // Test Policy 6 (Cancelled)
        policyToUpdate.VRNA__Status__c = 'New';
        update policyToUpdate;

        // Verify results
        VRNA__Policy__c updatedPolicy = [
            SELECT Id, Active_Policy__c
            FROM VRNA__Policy__c
            WHERE Id = :policyToUpdate.Id
        ];
        System.assertEquals(true, updatedPolicy.Active_Policy__c, 'Policy should be active after status update');
    }

    /**
     * @description Tests the update scenario with date changes
     */
    @isTest
    static void testUpdateDates() {
        // Setup
        Map<String, Object> testData = setupTestData();
        List<VRNA__Policy__c> policies = (List<VRNA__Policy__c>) testData.get('policies');

        // Update dates to make inactive policy active
        VRNA__Policy__c policyToUpdate = policies[2]; // Test Policy 3 (Future date)
        policyToUpdate.VRNA__Effective_Date__c = Date.today().addDays(-30);
        update policyToUpdate;

        // Verify results
        VRNA__Policy__c updatedPolicy = [
            SELECT Id, Active_Policy__c
            FROM VRNA__Policy__c
            WHERE Id = :policyToUpdate.Id
        ];
        System.assertEquals(true, updatedPolicy.Active_Policy__c, 'Policy should be active after date update');
    }

    /**
     * @description Tests the update scenario with CCV flag change
     */
    @isTest
    static void testUpdateCCV() {
        // Setup
        Map<String, Object> testData = setupTestData();
        List<VRNA__Policy__c> policies = (List<VRNA__Policy__c>) testData.get('policies');

        // Update CCV flag to make inactive policy active
        VRNA__Policy__c policyToUpdate = policies[4]; // Test Policy 5 (CCV Policy)
        policyToUpdate.CCV_Policy__c = false;
        update policyToUpdate;

        // Verify results
        VRNA__Policy__c updatedPolicy = [
            SELECT Id, Active_Policy__c
            FROM VRNA__Policy__c
            WHERE Id = :policyToUpdate.Id
        ];
        System.assertEquals(true, updatedPolicy.Active_Policy__c, 'Policy should be active after CCV flag update');
    }

    /**
     * @description Tests the update scenario with no relevant field changes
     */
    @isTest
    static void testUpdateNoChanges() {
        // Setup
        Map<String, Object> testData = setupTestData();
        List<VRNA__Policy__c> policies = (List<VRNA__Policy__c>) testData.get('policies');

        // Update non-relevant field
        VRNA__Policy__c policyToUpdate = policies[0]; // Test Policy 1 (Active)
        String originalName = policyToUpdate.Name;
        policyToUpdate.Name = 'Updated Name';
        update policyToUpdate;

        // Verify results
        VRNA__Policy__c updatedPolicy = [
            SELECT Id, Active_Policy__c, Name
            FROM VRNA__Policy__c
            WHERE Id = :policyToUpdate.Id
        ];
        System.assertEquals(
            true,
            updatedPolicy.Active_Policy__c,
            'Policy should remain active after non-relevant field update'
        );
        System.assertNotEquals(originalName, updatedPolicy.Name, 'Name should be updated');
    }

    /**
     * @description Tests the update scenario with multiple field changes
     */
    @isTest
    static void testUpdateMultipleFields() {
        // Setup
        Map<String, Object> testData = setupTestData();
        List<VRNA__Policy__c> policies = (List<VRNA__Policy__c>) testData.get('policies');

        // Update multiple fields
        VRNA__Policy__c policyToUpdate = policies[5]; // Test Policy 6 (Inactive)
        policyToUpdate.VRNA__Status__c = 'New';
        policyToUpdate.VRNA__Effective_Date__c = Date.today().addDays(-30);
        policyToUpdate.VRNA__Expiration_Date__c = Date.today().addDays(335);
        update policyToUpdate;

        // Verify results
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
}
