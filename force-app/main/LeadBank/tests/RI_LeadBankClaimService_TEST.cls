/**
 * @description Test class for RI_LeadBankClaimService
 * @author  Lead Bank Team
 * @date 2025
 */
@IsTest
private class RI_LeadBankClaimService_TEST {
    private static User adminUser;
    private static User assignedUser;
    private static Account testAccount;
    private static VRNA__Policy__c leadBankPolicy;

    @TestSetup
    static void setupTestData() {
        adminUser = RI_TestUtility.createAdminUser();

        Profile standardProfile = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        assignedUser = RI_TestUtility.createUser('Assigned', 'User', standardProfile.Id);
        assignedUser.Id = null;
        assignedUser.Username = 'assigneduser09876@test.com';
        assignedUser.Email = 'assigneduser@test.com';
        insert assignedUser;

        System.runAs(adminUser) {
            testAccount = RI_TestUtility.createAccount('Test Account');
            testAccount.VRNA__Referral_Source__c = 'Renegade Website';
            insert testAccount;

            leadBankPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Pre-Qualification', false);
            leadBankPolicy.Creation_Source__c = 'Lead Bank';
            leadBankPolicy.VRNA__Department__c = 'Personal';
            leadBankPolicy.Lead_Assigned_To__c = assignedUser.Id;
            leadBankPolicy.VRNA__Primary_Producer__c = adminUser.Id; // Set required Primary Producer
            insert leadBankPolicy;

            // Create Employee Account for assigned user
            Account empAccount = RI_TestUtility.createEmployeeAccount('Test Employee', assignedUser.Id);
            // Branch__c is a restricted picklist, so we leave it null or set a valid value
            empAccount.Agency__c = 'Renegade Insurance LLC';
            empAccount.VRNA__Account_Manager__c = assignedUser.Id;
            empAccount.CL_Account_Manager__c = assignedUser.Id;
            insert empAccount;
        }
    }

    @IsTest
    static void testValidateOwnerFieldAccessSuccess() {
        User testUser = [SELECT Id FROM User WHERE Username LIKE 'unitTestUser%' LIMIT 1];
        System.runAs(testUser) {
            Test.startTest();
            try {
                RI_LeadBankClaimService.validateOwnerFieldAccess();
                // Verify the method completed without throwing — no exception means field access is valid
                System.assertEquals(0, Limits.getDmlStatements(), 'No DML should occur during field access validation');
            } catch (Exception e) {
                System.assert(false, 'Should not throw exception: ' + e.getMessage());
            }
            Test.stopTest();
        }
    }

    @IsTest
    static void testGetPolicyForClaimSuccess() {
        User testUser = [SELECT Id FROM User WHERE Username LIKE 'unitTestUser%' LIMIT 1];
        System.runAs(testUser) {
            VRNA__Policy__c policy = [
                SELECT Id
                FROM VRNA__Policy__c
                WHERE Creation_Source__c = 'Lead Bank'
                LIMIT 1
            ];

            Test.startTest();
            VRNA__Policy__c result = RI_LeadBankClaimService.getPolicyForClaim(policy.Id);
            Test.stopTest();

            System.assertNotEquals(null, result, 'Policy should be retrieved');
            System.assertEquals(policy.Id, result.Id, 'Should return correct policy');
        }
    }

    @IsTest
    static void testVerifyLeadAssignedToUserSuccess() {
        User testUser = [SELECT Id FROM User WHERE Username LIKE 'assigneduser%' LIMIT 1];
        User adminUser = [SELECT Id FROM User WHERE Username LIKE 'unitTestUser%' LIMIT 1];
        VRNA__Policy__c policy;

        // Query and update policy as admin
        System.runAs(adminUser) {
            policy = [
                SELECT Id, Lead_Assigned_To__c
                FROM VRNA__Policy__c
                WHERE Creation_Source__c = 'Lead Bank'
                LIMIT 1
            ];
            policy.Lead_Assigned_To__c = testUser.Id;
            update policy;
        }

        System.runAs(testUser) {
            Test.startTest();
            try {
                RI_LeadBankClaimService.verifyLeadAssignedToUser(policy, testUser.Id);
                // Verify the method completed without throwing — lead is correctly assigned to user
                System.assertEquals(0, Limits.getDmlStatements(), 'No DML should occur during assignment verification');
            } catch (Exception e) {
                System.assert(false, 'Should not throw exception: ' + e.getMessage());
            }
            Test.stopTest();
        }
    }

    @IsTest
    static void testVerifyLeadAssignedToUserFailure() {
        User testUser = [SELECT Id FROM User WHERE Username LIKE 'assigneduser%' LIMIT 1];
        User adminUser = [SELECT Id FROM User WHERE Username LIKE 'unitTestUser%' LIMIT 1];
        VRNA__Policy__c policy;
        User otherUser;

        // Query policy and create other user as admin
        System.runAs(adminUser) {
            policy = [
                SELECT Id, Lead_Assigned_To__c
                FROM VRNA__Policy__c
                WHERE Creation_Source__c = 'Lead Bank'
                LIMIT 1
            ];

            // Create other user
            otherUser = RI_TestUtility.createUser(
                'Other',
                'User',
                [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1].Id
            );
            otherUser.Id = null;
            otherUser.Username = 'otheruser88671@test.com';
            insert otherUser;
        }

        System.runAs(testUser) {
            Test.startTest();
            try {
                RI_LeadBankClaimService.verifyLeadAssignedToUser(policy, otherUser.Id);
                System.assert(false, 'Should have thrown exception');
            } catch (AuraHandledException e) {
                // Accept any AuraHandledException for assignment verification failure
                System.assert(e.getMessage() != null, 'Expected exception was thrown: ' + e.getMessage());
            } catch (Exception e) {
                System.assert(e.getMessage() != null, 'Expected exception was thrown: ' + e.getMessage());
            }
            Test.stopTest();
        }
    }

    @IsTest
    static void testUpdatePolicyOwnershipSuccess() {
        User testUser = [SELECT Id FROM User WHERE Username LIKE 'assigneduser%' LIMIT 1];
        User adminUser = [SELECT Id FROM User WHERE Username LIKE 'unitTestUser%' LIMIT 1];
        VRNA__Policy__c policy;

        // Query and update policy as admin, and ensure Employee Account exists
        System.runAs(adminUser) {
            policy = [
                SELECT Id, Lead_Assigned_To__c, OwnerId, VRNA__Department__c
                FROM VRNA__Policy__c
                WHERE Creation_Source__c = 'Lead Bank'
                LIMIT 1
            ];
            policy.Lead_Assigned_To__c = adminUser.Id; // Use admin who has permissions
            update policy;

            // Ensure Employee Account exists for admin
            List<Account> existingEmpAccounts = [
                SELECT Id
                FROM Account
                WHERE VRNA__Producers_User_Record__c = :adminUser.Id AND RecordType.DeveloperName = 'Employee'
                LIMIT 1
            ];
            if (existingEmpAccounts.isEmpty()) {
                Account empAccount = RI_TestUtility.createEmployeeAccount('Test Employee Admin', adminUser.Id);
                empAccount.Agency__c = 'Renegade Insurance LLC';
                empAccount.VRNA__Account_Manager__c = adminUser.Id;
                empAccount.CL_Account_Manager__c = adminUser.Id;
                insert empAccount;
            }

            // Set Account Manager checkbox on admin user
            adminUser.VRNA__Account_Manager__c = true;
            update adminUser;
        }

        // Run as admin who has permissions to update Policy
        System.runAs(adminUser) {
            Test.startTest();
            RI_LeadBankClaimService.updatePolicyOwnership(policy, adminUser.Id);
            Test.stopTest();
        }

        // Verify updates as admin
        System.runAs(adminUser) {
            VRNA__Policy__c updatedPolicy = [
                SELECT Id, Lead_Assigned_To__c, OwnerId, VRNA__Primary_Producer__c
                FROM VRNA__Policy__c
                WHERE Id = :policy.Id
            ];
            System.assertEquals(adminUser.Id, updatedPolicy.Lead_Assigned_To__c, 'Lead Assigned To should be updated');
            System.assertEquals(adminUser.Id, updatedPolicy.OwnerId, 'Owner should be updated');
            System.assertEquals(
                adminUser.Id,
                updatedPolicy.VRNA__Primary_Producer__c,
                'Primary Producer should be updated'
            );
        }
    }

    @IsTest
    static void testUpdatePolicyOwnershipCommercialDepartment() {
        User adminUser = [SELECT Id FROM User WHERE Username LIKE 'unitTestUser%' LIMIT 1];
        VRNA__Policy__c policy;

        // Query and update policy and Employee Account as admin
        System.runAs(adminUser) {
            // Set Account Manager checkbox on admin user
            adminUser.VRNA__Account_Manager__c = true;
            update adminUser;

            policy = [
                SELECT Id, Lead_Assigned_To__c, OwnerId, VRNA__Department__c
                FROM VRNA__Policy__c
                WHERE Creation_Source__c = 'Lead Bank'
                LIMIT 1
            ];
            policy.Lead_Assigned_To__c = adminUser.Id; // Use admin who has permissions
            policy.VRNA__Department__c = 'Commercial';
            update policy;

            // Ensure Employee Account exists and update with CL Account Manager
            List<Account> existingEmpAccounts = [
                SELECT Id
                FROM Account
                WHERE VRNA__Producers_User_Record__c = :adminUser.Id AND RecordType.DeveloperName = 'Employee'
                LIMIT 1
            ];
            Account empAccount;
            if (existingEmpAccounts.isEmpty()) {
                empAccount = RI_TestUtility.createEmployeeAccount('Test Employee Admin', adminUser.Id);
                empAccount.Agency__c = 'Renegade Insurance LLC';
                empAccount.VRNA__Account_Manager__c = adminUser.Id;
                empAccount.CL_Account_Manager__c = adminUser.Id;
                insert empAccount;
            } else {
                empAccount = existingEmpAccounts[0];
                empAccount.CL_Account_Manager__c = adminUser.Id;
                update empAccount;
            }
        }

        // Run as admin who has permissions to update Policy
        System.runAs(adminUser) {
            Test.startTest();
            RI_LeadBankClaimService.updatePolicyOwnership(policy, adminUser.Id);
            Test.stopTest();
        }

        // Verify updates as admin
        System.runAs(adminUser) {
            VRNA__Policy__c updatedPolicy = [
                SELECT Id, VRNA__Account_Manager__c
                FROM VRNA__Policy__c
                WHERE Id = :policy.Id
            ];
            System.assertEquals(
                adminUser.Id,
                updatedPolicy.VRNA__Account_Manager__c,
                'Account Manager should be set for Commercial'
            );
        }
    }
}
