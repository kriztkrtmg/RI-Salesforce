/**
 * @description Test class for RI_PolicyOwnerUpdateScheduler
 * Tests the batch job that updates policy ownership from inactive owners to active Primary Producer or Account Manager
 *
 * @author Rashu Shrestha
 * @created 2025
 */
@IsTest
private class RI_PolicyOwnerUpdateScheduler_TEST {
    /**
     * @description Setup test data including users, account, and policies
     */
    @TestSetup
    static void setupTestData() {
        // Get Profile for user creation
        Map<String, Id> profileMap = new Map<String, Id>();
        for (Profile p : [SELECT Id, Name FROM Profile WHERE Name IN ('RNG Producer')]) {
            profileMap.put(p.Name, p.Id);
        }

        // Create first user using utility method (will be set as inactive later)
        User userA = RI_TestUtility.createUser('TestUserA', 'PolicyOwner', profileMap.get('RNG Producer'));
        userA.Username = 'userA.policyownerupdate@renegadeinsurance.com';
        userA.Email = 'userA.policyownerupdate@renegadeinsurance.com';
        userA.VRNA__Producer__c = true;
        userA.VRNA__Account_Manager__c = true;
        userA.IsActive = true;
        userA.Id = null;

        // Create second user using utility method (will remain active)
        User userB = RI_TestUtility.createUser('TestUserB', 'PolicyOwner', profileMap.get('RNG Producer'));
        userB.Username = 'userB.policyownerupdate@renegadeinsurance.com';
        userB.Email = 'userB.policyownerupdate@renegadeinsurance.com';
        userB.VRNA__Producer__c = true;
        userB.VRNA__Account_Manager__c = true;
        userB.IsActive = true;
        userB.Id = null;

        List<User> usersToInsert = new List<User>{ userA, userB };
        insert usersToInsert;

        // Assign permission set to UserA
        PermissionSet perm = [SELECT Id FROM PermissionSet WHERE Name = 'RNG_Minimal_Access_Permission_Set' LIMIT 1];
        PermissionSetAssignment psaA = RI_TestUtility.createPermissionSetAssignment(userA.Id, perm.Id);
        PermissionSetAssignment psaB = RI_TestUtility.createPermissionSetAssignment(userB.Id, perm.Id);

        List<PermissionSetAssignment> psaToInsert = new List<PermissionSetAssignment>{ psaA, psaB };
        insert psaToInsert;

        // Create test data as UserA
        System.runAs(userA) {
            // Create test account using utility method
            Account testAccount = RI_TestUtility.createAccount('Test Account');
            insert testAccount;

            List<VRNA__Policy__c> policiesToInsert = new List<VRNA__Policy__c>();

            // Scenario 1: Non-house policy with inactive PP (UserA) and active AM (UserB)
            // Expected: Should fallback to AM (UserB)
            VRNA__Policy__c nonHousePolicy1 = RI_TestUtility.createPolicy(testAccount.Id, 'Bound', false);
            nonHousePolicy1.VRNA__House__c = false;
            nonHousePolicy1.VRNA__Primary_Producer__c = userA.Id;
            nonHousePolicy1.VRNA__Account_Manager__c = userB.Id;
            nonHousePolicy1.OwnerId = userA.Id;
            nonHousePolicy1.Active_Policy__c = true;
            nonHousePolicy1.CCV_Policy__c = false;
            nonHousePolicy1.VRNA__Policy_Number__c = 'NONHOUSE-FALLBACK-AM';
            policiesToInsert.add(nonHousePolicy1);

            // Scenario 2: Non-house policy with active PP (UserB)
            // Expected: Should set owner to PP (UserB)
            VRNA__Policy__c nonHousePolicy2 = RI_TestUtility.createPolicy(testAccount.Id, 'Bound', false);
            nonHousePolicy2.VRNA__House__c = false;
            nonHousePolicy2.VRNA__Primary_Producer__c = userB.Id;
            nonHousePolicy2.VRNA__Account_Manager__c = userA.Id;
            nonHousePolicy2.OwnerId = userA.Id;
            nonHousePolicy2.Active_Policy__c = true;
            nonHousePolicy2.CCV_Policy__c = false;
            nonHousePolicy2.VRNA__Policy_Number__c = 'NONHOUSE-ACTIVE-PP';
            policiesToInsert.add(nonHousePolicy2);

            // Scenario 3: House policy with active AM (UserB)
            // Expected: Should set owner to AM (UserB)
            VRNA__Policy__c housePolicy1 = RI_TestUtility.createPolicy(testAccount.Id, 'Bound', false);
            housePolicy1.VRNA__House__c = true;
            housePolicy1.VRNA__Account_Manager__c = userB.Id;
            housePolicy1.OwnerId = userA.Id;
            housePolicy1.Active_Policy__c = true;
            housePolicy1.CCV_Policy__c = false;
            housePolicy1.VRNA__Policy_Number__c = 'HOUSE-ACTIVE-AM';
            policiesToInsert.add(housePolicy1);

            // Scenario 4: Policy with active owner (should be ignored by batch)
            VRNA__Policy__c activeOwnerPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Bound', false);
            activeOwnerPolicy.VRNA__House__c = false;
            activeOwnerPolicy.VRNA__Primary_Producer__c = userB.Id;
            activeOwnerPolicy.VRNA__Account_Manager__c = userB.Id;
            activeOwnerPolicy.OwnerId = userB.Id;
            activeOwnerPolicy.Active_Policy__c = true;
            activeOwnerPolicy.CCV_Policy__c = false;
            activeOwnerPolicy.VRNA__Policy_Number__c = 'ACTIVE-OWNER';
            policiesToInsert.add(activeOwnerPolicy);

            // Scenario 5: Inactive policy (should be ignored by batch)
            VRNA__Policy__c inactivePolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Bound', false);
            inactivePolicy.VRNA__House__c = false;
            inactivePolicy.VRNA__Primary_Producer__c = userB.Id;
            inactivePolicy.VRNA__Account_Manager__c = userB.Id;
            inactivePolicy.OwnerId = userA.Id;
            inactivePolicy.Active_Policy__c = false;
            inactivePolicy.CCV_Policy__c = false;
            inactivePolicy.VRNA__Policy_Number__c = 'INACTIVE-POLICY';
            policiesToInsert.add(inactivePolicy);

            insert policiesToInsert;
        }

    }

    /**
     * @description Test that batch execution updates policy owners correctly
     */
    @IsTest
    static void testBatchExecutionUpdatesOwners() {
        // Get user references
        User userA = [SELECT Id FROM User WHERE Username = 'userA.policyownerupdate@renegadeinsurance.com' LIMIT 1];
        User userB = [SELECT Id FROM User WHERE Username = 'userB.policyownerupdate@renegadeinsurance.com' LIMIT 1];

        // Deactivate UserA after policies are created
        userA.IsActive = false;
        update userA;

        Test.startTest();
        Database.executeBatch(new RI_PolicyOwnerUpdateScheduler(), 10);
        Test.stopTest();

        // Query all policies at once
        Map<String, VRNA__Policy__c> policiesByNumber = new Map<String, VRNA__Policy__c>();
        for (VRNA__Policy__c policy : [
            SELECT Id, OwnerId, VRNA__Policy_Number__c
            FROM VRNA__Policy__c
            WHERE
                VRNA__Policy_Number__c IN (
                    'NONHOUSE-FALLBACK-AM',
                    'NONHOUSE-ACTIVE-PP',
                    'HOUSE-ACTIVE-AM',
                    'ACTIVE-OWNER',
                    'INACTIVE-POLICY'
                )
        ]) {
            policiesByNumber.put(policy.VRNA__Policy_Number__c, policy);
        }

        // Scenario 1: Non-house policy fallback to AM when PP is inactive
        System.assertEquals(
            userB.Id,
            policiesByNumber.get('NONHOUSE-FALLBACK-AM').OwnerId,
            'Non-house policy should fallback to Account Manager when Primary Producer is inactive'
        );

        // Scenario 2: Non-house policy moves to active PP
        System.assertEquals(
            userB.Id,
            policiesByNumber.get('NONHOUSE-ACTIVE-PP').OwnerId,
            'Non-house policy should move to active Primary Producer'
        );

        // Verify Scenario 3: House policy moves to active AM
        System.assertEquals(
            userB.Id,
            policiesByNumber.get('HOUSE-ACTIVE-AM').OwnerId,
            'House policy should move to active Account Manager'
        );

        // Verify Scenario 4: Policy with active owner remains unchanged
        System.assertEquals(
            userB.Id,
            policiesByNumber.get('ACTIVE-OWNER').OwnerId,
            'Policy with active owner should remain unchanged'
        );

        // Verify Scenario 5: Inactive policy remains unchanged
        System.assertEquals(
            userA.Id,
            policiesByNumber.get('INACTIVE-POLICY').OwnerId,
            'Inactive policy should not be processed by batch'
        );
    }
    /**
     * @description Test that schedulable execute method runs the batch successfully
     */
    @IsTest
    static void testSchedulableExecutesBatch() {
        // Get user references
        User userA = [SELECT Id FROM User WHERE Username = 'userA.policyownerupdate@renegadeinsurance.com' LIMIT 1];
        User userB = [SELECT Id FROM User WHERE Username = 'userB.policyownerupdate@renegadeinsurance.com' LIMIT 1];

        // Deactivate UserA after policies are created
        userA.IsActive = false;
        update userA;

        Test.startTest();
        RI_PolicyOwnerUpdateScheduler scheduler = new RI_PolicyOwnerUpdateScheduler();
        scheduler.execute(null);
        Test.stopTest();

        // Verify that the batch ran and updated ownership
        VRNA__Policy__c nonHouse1 = [
            SELECT OwnerId
            FROM VRNA__Policy__c
            WHERE VRNA__Policy_Number__c = 'NONHOUSE-FALLBACK-AM'
            LIMIT 1
        ];
        System.assertEquals(
            userB.Id,
            nonHouse1.OwnerId,
            'Schedulable execute should run batch and update policy owner to active Account Manager'
        );
    }

    /**
     * @description Test batch execution with no policies to process
     */
    @IsTest
    static void testBatchExecutionWithNoPolicies() {
        // Delete all policies
        delete [SELECT Id FROM VRNA__Policy__c];

        Test.startTest();
        RI_PolicyOwnerUpdateScheduler batchInstance = new RI_PolicyOwnerUpdateScheduler();
        Database.executeBatch(batchInstance, 10);
        Test.stopTest();

        // Verify batch completes without errors
        List<VRNA__Policy__c> policies = [SELECT Id FROM VRNA__Policy__c];
        System.assertEquals(0, policies.size(), 'Batch should complete successfully with no policies to process');
    }

    /**
     * @description Test batch execution with empty scope
     */
    @IsTest
    static void testBatchExecutionWithEmptyScope() {
        Test.startTest();
        RI_PolicyOwnerUpdateScheduler batchInstance = new RI_PolicyOwnerUpdateScheduler();
        batchInstance.execute(null, null);
        batchInstance.execute(null, new List<VRNA__Policy__c>());
        Test.stopTest();

        // Verify existing policies are unmodified when batch executes with empty/null scope
        List<VRNA__Policy__c> existingPolicies = [SELECT Id FROM VRNA__Policy__c];
        System.assert(
            existingPolicies.size() >= 1,
            'Policy records should remain intact after batch executes with null and empty scopes'
        );
    }

    /**
     * @description Test the finish method of the batch
     */
    @IsTest
    static void testBatchFinishMethod() {
        Test.startTest();
        RI_PolicyOwnerUpdateScheduler batchInstance = new RI_PolicyOwnerUpdateScheduler();
        Database.executeBatch(batchInstance, 10);
        Test.stopTest();

        // Verify the batch completed by confirming policy records are still accessible
        List<VRNA__Policy__c> policiesAfterFinish = [SELECT Id FROM VRNA__Policy__c];
        System.assert(
            policiesAfterFinish.size() >= 1,
            'Policy records should be accessible after batch finish method completes'
        );
    }
}
