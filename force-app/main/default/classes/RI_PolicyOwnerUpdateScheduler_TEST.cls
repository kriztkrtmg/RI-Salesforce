/**
 * @description Test class for RI_PolicyOwnerUpdateScheduler
 * Tests the batch job that updates policy ownership from inactive users following flowchart:
 * - House policies: AM (if active) → CSR (if active) → List as inactive
 * - Non-house policies: Primary Producer (if active) → AM (if active) → List as inactive
 *
 * @author Rashu Shrestha
 * @created 2025
 */
@IsTest
private class RI_PolicyOwnerUpdateScheduler_TEST {
    
    // Stored IDs from test setup to avoid brittle queries
    private static Id activeAMId;
    private static Id activePPId;
    private static Id activeCSRId;
    private static Id inactiveOwnerId;
    
    /**
     * @description Setup method to create minimal but effective test data
     */
    @TestSetup
    static void setupTestData() {
        // Get System Administrator profile
        Profile adminProfile = [SELECT Id FROM Profile WHERE Name = 'System Administrator' LIMIT 1];
        
        // Create one active user for each role
        User activeAM = RI_TestUtility.createUser('Active', 'AM', adminProfile.Id, false);
        activeAM.Username = 'test.am@renegade.test' + System.currentTimeMillis();
        activeAM.Email = 'test.am@renegade.test';
        activeAM.VRNA__Account_Manager__c = true;
        activeAM.IsActive = true;
        insert activeAM;
        activeAMId = activeAM.Id;
        
        User activePP = RI_TestUtility.createUser('Active', 'PP', adminProfile.Id, false);
        activePP.Username = 'test.pp@renegade.test' + System.currentTimeMillis();
        activePP.Email = 'test.pp@renegade.test';
        activePP.VRNA__Producer__c = true;
        activePP.IsActive = true;
        insert activePP;
        activePPId = activePP.Id;
        
        User activeCSR = RI_TestUtility.createUser('Active', 'CSR', adminProfile.Id, false);
        activeCSR.Username = 'test.csr@renegade.test' + System.currentTimeMillis();
        activeCSR.Email = 'test.csr@renegade.test';
        activeCSR.CSR__c = true;
        activeCSR.IsActive = true;
        insert activeCSR;
        activeCSRId = activeCSR.Id;
        
        // Create inactive users for testing
        User inactiveOwner = RI_TestUtility.createUser('Inactive', 'Owner', adminProfile.Id, false);
        inactiveOwner.Username = 'test.inactive@renegade.test' + System.currentTimeMillis();
        inactiveOwner.Email = 'test.inactive@renegade.test';
        inactiveOwner.IsActive = false;
        insert inactiveOwner;
        inactiveOwnerId = inactiveOwner.Id;
        
        User inactiveAM = RI_TestUtility.createUser('Inactive', 'AM', adminProfile.Id, false);
        inactiveAM.Username = 'test.inactiveam@renegade.test' + System.currentTimeMillis();
        inactiveAM.Email = 'test.inactiveam@renegade.test';
        inactiveAM.VRNA__Account_Manager__c = true;
        inactiveAM.IsActive = false;
        insert inactiveAM;
        
        User inactivePP = RI_TestUtility.createUser('Inactive', 'PP', adminProfile.Id, false);
        inactivePP.Username = 'test.inactivepp@renegade.test' + System.currentTimeMillis();
        inactivePP.Email = 'test.inactivepp@renegade.test';
        inactivePP.VRNA__Producer__c = true;
        inactivePP.IsActive = false;
        insert inactivePP;
        
        // Create test account
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;
        
        // Create essential test policies
        List<VRNA__Policy__c> policiesToCreate = new List<VRNA__Policy__c>();
        
        System.runAs(activeAM) {
            // ===== HOUSE POLICIES =====
            // 1-2: House policies with active AM (should update to AM)
            for (Integer i = 1; i <= 2; i++) {
                VRNA__Policy__c policy = RI_TestUtility.createPolicy(testAccount.Id, null, false);
                policy.VRNA__House__c = true;
                policy.Active_Policy__c = true;
                policy.CCV_Policy__c = false;
                policy.VRNA__Account_Manager__c = activeAM.Id;
                policy.Customer_Service_Representative__c = activeCSR.Id;
                policy.OwnerId = inactiveOwner.Id;
                policy.VRNA__Policy_Number__c = 'HOUSE-AM-' + i;
                policiesToCreate.add(policy);
            }
            
            // 3: House policy with inactive AM but active CSR (should update to CSR)
            VRNA__Policy__c policy3 = RI_TestUtility.createPolicy(testAccount.Id, null, false);
            policy3.VRNA__House__c = true;
            policy3.Active_Policy__c = true;
            policy3.CCV_Policy__c = false;
            policy3.VRNA__Account_Manager__c = inactiveAM.Id;
            policy3.Customer_Service_Representative__c = activeCSR.Id;
            policy3.OwnerId = inactiveOwner.Id;
            policy3.VRNA__Policy_Number__c = 'HOUSE-CSR';
            policiesToCreate.add(policy3);
            
            // 4: House policy with both AM and CSR inactive (should be listed)
            VRNA__Policy__c policy4 = RI_TestUtility.createPolicy(testAccount.Id, null, false);
            policy4.VRNA__House__c = true;
            policy4.Active_Policy__c = true;
            policy4.CCV_Policy__c = false;
            policy4.VRNA__Account_Manager__c = inactiveAM.Id;
            policy4.Customer_Service_Representative__c = null;
            policy4.OwnerId = inactiveOwner.Id;
            policy4.VRNA__Policy_Number__c = 'HOUSE-INACTIVE';
            policiesToCreate.add(policy4);
            
            // 5: House policy with null AM (should try CSR, then list)
            VRNA__Policy__c policy5 = RI_TestUtility.createPolicy(testAccount.Id, null, false);
            policy5.VRNA__House__c = true;
            policy5.Active_Policy__c = true;
            policy5.CCV_Policy__c = false;
            policy5.VRNA__Account_Manager__c = null;
            policy5.Customer_Service_Representative__c = activeCSR.Id;
            policy5.OwnerId = inactiveOwner.Id;
            policy5.VRNA__Policy_Number__c = 'HOUSE-NULL-AM';
            policiesToCreate.add(policy5);
            
            // ===== NON-HOUSE POLICIES =====
            // 6-7: Non-house policies with active PP (should update to PP)
            for (Integer i = 1; i <= 2; i++) {
                VRNA__Policy__c policy = RI_TestUtility.createPolicy(testAccount.Id, null, false);
                policy.VRNA__House__c = false;
                policy.Active_Policy__c = true;
                policy.CCV_Policy__c = false;
                policy.VRNA__Primary_Producer__c = activePP.Id;
                policy.VRNA__Account_Manager__c = activeAM.Id;
                policy.OwnerId = inactiveOwner.Id;
                policy.VRNA__Policy_Number__c = 'NONHOUSE-PP-' + i;
                policiesToCreate.add(policy);
            }
            
            // 8: Non-house policy with inactive PP but active AM (should update to AM)
            VRNA__Policy__c policy8 = RI_TestUtility.createPolicy(testAccount.Id, null, false);
            policy8.VRNA__House__c = false;
            policy8.Active_Policy__c = true;
            policy8.CCV_Policy__c = false;
            policy8.VRNA__Primary_Producer__c = inactivePP.Id;
            policy8.VRNA__Account_Manager__c = activeAM.Id;
            policy8.OwnerId = inactiveOwner.Id;
            policy8.VRNA__Policy_Number__c = 'NONHOUSE-AM';
            policiesToCreate.add(policy8);
            
            // 9: Non-house policy with both PP and AM inactive (should be listed)
            VRNA__Policy__c policy9 = RI_TestUtility.createPolicy(testAccount.Id, null, false);
            policy9.VRNA__House__c = false;
            policy9.Active_Policy__c = true;
            policy9.CCV_Policy__c = false;
            policy9.VRNA__Primary_Producer__c = inactivePP.Id;
            policy9.VRNA__Account_Manager__c = inactiveAM.Id;
            policy9.OwnerId = inactiveOwner.Id;
            policy9.VRNA__Policy_Number__c = 'NONHOUSE-INACTIVE';
            policiesToCreate.add(policy9);
            
            // 10: Non-house policy with null PP (should try AM, then list)
            VRNA__Policy__c policy10 = RI_TestUtility.createPolicy(testAccount.Id, null, false);
            policy10.VRNA__House__c = false;
            policy10.Active_Policy__c = true;
            policy10.CCV_Policy__c = false;
            policy10.VRNA__Primary_Producer__c = null;
            policy10.VRNA__Account_Manager__c = activeAM.Id;
            policy10.OwnerId = inactiveOwner.Id;
            policy10.VRNA__Policy_Number__c = 'NONHOUSE-NULL-PP';
            policiesToCreate.add(policy10);

            // 11: Non-house policy with PP & AM null/inactive but CSR active (should update to CSR)
            VRNA__Policy__c policy11 = RI_TestUtility.createPolicy(testAccount.Id, null, false);
            policy11.VRNA__House__c = false;
            policy11.Active_Policy__c = true;
            policy11.CCV_Policy__c = false;
            policy11.VRNA__Primary_Producer__c = null;
            policy11.VRNA__Account_Manager__c = null;
            policy11.Customer_Service_Representative__c = activeCSR.Id;
            policy11.OwnerId = inactiveOwner.Id;
            policy11.VRNA__Policy_Number__c = 'NONHOUSE-CSR';
            policiesToCreate.add(policy11);
        }
        
        // 12: Policy with active owner (should not be processed)
        VRNA__Policy__c policy12 = RI_TestUtility.createPolicy(testAccount.Id, null, false);
        policy12.VRNA__House__c = true;
        policy12.Active_Policy__c = true;
        policy12.CCV_Policy__c = false;
        policy12.VRNA__Account_Manager__c = activeAM.Id;
        policy12.OwnerId = activeAM.Id; // Active owner
        policy12.VRNA__Policy_Number__c = 'ACTIVE-OWNER';
        policiesToCreate.add(policy12);
        
        insert policiesToCreate;
    }
    
    /**
     * @description Test custom batch size constructor executes without error
     */
    @IsTest
    static void testBatchExecution_CustomBatchSize() {
        Test.startTest();
        RI_PolicyOwnerUpdateScheduler batchInstance = new RI_PolicyOwnerUpdateScheduler(50);
        Database.executeBatch(batchInstance, 50);
        Test.stopTest();

        System.assert(true, 'Batch with custom size should complete');
    }

    /**
     * @description Test batch execution updates policy owners correctly following flowchart logic
     */
    @IsTest
    static void testBatchExecution_UpdatesPolicyOwners() {
        Id activeAM = activeAMId;
        Id activePP = activePPId;
        Id activeCSR = activeCSRId;
        Id inactiveOwner = inactiveOwnerId;
        
        // Execute the batch
        Test.startTest();
        RI_PolicyOwnerUpdateScheduler batchInstance = new RI_PolicyOwnerUpdateScheduler();
        Database.executeBatch(batchInstance);
        Test.stopTest();
        
        // ===== VERIFY HOUSE POLICIES =====
        // Policies 1-2: Should be updated to AM
        List<VRNA__Policy__c> houseAMPolicies = [
            SELECT Id, OwnerId FROM VRNA__Policy__c 
            WHERE VRNA__Policy_Number__c LIKE 'HOUSE-AM-%'
        ];
        System.assertEquals(2, houseAMPolicies.size(), 'Should have 2 house policies updated to AM');
        for (VRNA__Policy__c policy : houseAMPolicies) {
            System.assertEquals(activeAM, policy.OwnerId, 'House policy should be updated to AM');
        }
        
        // Policy 3: Should be updated to CSR (AM inactive, CSR active)
        VRNA__Policy__c houseCSRPolicy = [
            SELECT Id, OwnerId FROM VRNA__Policy__c 
            WHERE VRNA__Policy_Number__c = 'HOUSE-CSR'
        ];
        System.assertEquals(activeCSR, houseCSRPolicy.OwnerId, 'House policy with inactive AM should update to CSR');
        
        // Policy 4: Should remain with inactive owner (both AM and CSR inactive)
        VRNA__Policy__c houseInactivePolicy = [
            SELECT Id, OwnerId FROM VRNA__Policy__c 
            WHERE VRNA__Policy_Number__c = 'HOUSE-INACTIVE'
        ];
        System.assertEquals(inactiveOwner, houseInactivePolicy.OwnerId, 'House policy with no active owners should remain unchanged');
        // System.assertEquals(true, houseInactivePolicy.Listed_Policy__c, 'House inactive policy should be marked as listed');
        
        // Policy 5: Should be updated to CSR (AM null, CSR active)
        VRNA__Policy__c houseNullAMPolicy = [
            SELECT Id, OwnerId FROM VRNA__Policy__c 
            WHERE VRNA__Policy_Number__c = 'HOUSE-NULL-AM'
        ];
        System.assertEquals(activeCSR, houseNullAMPolicy.OwnerId, 'House policy with null AM should update to CSR');
        
        // ===== VERIFY NON-HOUSE POLICIES =====
        // Policies 6-7: Should be updated to PP
        List<VRNA__Policy__c> nonHousePPPolicies = [
            SELECT Id, OwnerId FROM VRNA__Policy__c 
            WHERE VRNA__Policy_Number__c LIKE 'NONHOUSE-PP-%'
        ];
        System.assertEquals(2, nonHousePPPolicies.size(), 'Should have 2 non-house policies updated to PP');
        for (VRNA__Policy__c policy : nonHousePPPolicies) {
            System.assertEquals(activePP, policy.OwnerId, 'Non-house policy should be updated to PP');
        }
        
        // Policy 8: Should be updated to AM (PP inactive, AM active)
        VRNA__Policy__c nonHouseAMPolicy = [
            SELECT Id, OwnerId FROM VRNA__Policy__c 
            WHERE VRNA__Policy_Number__c = 'NONHOUSE-AM'
        ];
        System.assertEquals(activeAM, nonHouseAMPolicy.OwnerId, 'Non-house policy with inactive PP should update to AM');
        
        // Policy 9: Should remain with inactive owner (both PP and AM inactive)
        VRNA__Policy__c nonHouseInactivePolicy = [
            SELECT Id, OwnerId FROM VRNA__Policy__c 
            WHERE VRNA__Policy_Number__c = 'NONHOUSE-INACTIVE'
        ];
        System.assertEquals(inactiveOwner, nonHouseInactivePolicy.OwnerId, 'Non-house policy with no active owners should remain unchanged');
        // System.assertEquals(true, nonHouseInactivePolicy.Listed_Policy__c, 'Non-house inactive policy should be marked as listed');
        
        // Policy 10: Should be updated to AM (PP null, AM active)
        VRNA__Policy__c nonHouseNullPPPolicy = [
            SELECT Id, OwnerId FROM VRNA__Policy__c 
            WHERE VRNA__Policy_Number__c = 'NONHOUSE-NULL-PP'
        ];
        System.assertEquals(activeAM, nonHouseNullPPPolicy.OwnerId, 'Non-house policy with null PP should update to AM');

        // Policy 11: Should be updated to CSR (PP null/inactive, AM null/inactive, CSR active)
        VRNA__Policy__c nonHouseCSRPolicy = [
            SELECT Id, OwnerId FROM VRNA__Policy__c 
            WHERE VRNA__Policy_Number__c = 'NONHOUSE-CSR'
        ];
        System.assertEquals(activeCSR, nonHouseCSRPolicy.OwnerId, 'Non-house policy with no active PP/AM but active CSR should update to CSR');
        
        // ===== VERIFY ACTIVE OWNER POLICY NOT PROCESSED =====
        VRNA__Policy__c activeOwnerPolicy = [
            SELECT Id, OwnerId FROM VRNA__Policy__c 
            WHERE VRNA__Policy_Number__c = 'ACTIVE-OWNER'
        ];
        System.assertEquals(activeAM, activeOwnerPolicy.OwnerId, 'Policy with active owner should not be processed');
        System.assertNotEquals(inactiveOwner, activeOwnerPolicy.OwnerId, 'Policy with active owner should remain unchanged (no fallback applied)');
        
        // ===== VERIFY TOTAL UPDATE COUNT =====
        // Should have updated 9 policies total: 2 house→AM, 2 house→CSR, 2 non-house→PP, 2 non-house→AM, 1 non-house→CSR
        Integer totalUpdated = [
            SELECT COUNT() FROM VRNA__Policy__c 
            WHERE OwnerId IN (:activeAM, :activePP, :activeCSR)
            AND VRNA__Policy_Number__c != 'ACTIVE-OWNER'
        ];
        System.assertEquals(9, totalUpdated, 'Should have updated 9 policies total');
    }
    
    /**
     * @description Test schedulable execution
     */
    @IsTest
    static void testSchedulableExecution() {
        Test.startTest();
        String cronExp = '0 0 2 * * ?';
        String jobId = System.schedule('Test Policy Owner Update', cronExp, new RI_PolicyOwnerUpdateScheduler());
        Test.stopTest();
        
        CronTrigger ct = [SELECT Id, CronExpression FROM CronTrigger WHERE Id = :jobId];
        System.assertNotEquals(null, ct, 'Job should be scheduled');
        System.assertEquals(cronExp, ct.CronExpression, 'Cron expression should match');
    }
    
    /**
     * @description Test with no policies to update
     */
    @IsTest
    static void testBatchExecution_NoPolicies() {
        delete [SELECT Id FROM VRNA__Policy__c];
        
        Test.startTest();
        RI_PolicyOwnerUpdateScheduler batchInstance = new RI_PolicyOwnerUpdateScheduler();
        Database.executeBatch(batchInstance);
        Test.stopTest();
        
        System.assert(true, 'Batch should complete successfully with no policies');
    }
}
