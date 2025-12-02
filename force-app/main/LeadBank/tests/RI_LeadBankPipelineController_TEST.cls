/**
 * @description Test class for RI_LeadBankPipelineController
 * @author  Lead Bank Team
 * @date 2025
 */
@IsTest
private class RI_LeadBankPipelineController_TEST {
    private static User adminUser;
    private static User regularUser;
    private static User assignedUser;
    private static Account testAccount;
    private static VRNA__Policy__c leadBankPolicy;
    private static VRNA__Policy__c nonLeadBankPolicy;
    private static PermissionSet leadAdminPermissionSet;

    @TestSetup
    static void setupTestData() {
        // Create admin user (already inserted by createAdminUser)
        adminUser = RI_TestUtility.createAdminUser();

        // Create regular user
        Profile standardProfile = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        regularUser = RI_TestUtility.createUser('Regular', 'User', standardProfile.Id);
        regularUser.Id = null;
        regularUser.Username = 'regularuser' + DateTime.now().getTime() + '@test.com';
        regularUser.Email = 'regularuser@test.com';
        insert regularUser;

        // Create assigned user
        assignedUser = RI_TestUtility.createUser('Assigned', 'User', standardProfile.Id);
        assignedUser.Id = null;
        assignedUser.Username = 'assigneduser' + DateTime.now().getTime() + '@test.com';
        assignedUser.Email = 'assigneduser@test.com';
        insert assignedUser;

        System.runAs(adminUser) {
            // Create or get Lead Admin Permission Set
            List<PermissionSet> existingPS = [
                SELECT Id, Name
                FROM PermissionSet
                WHERE Name = 'RNG_Lead_Admin_Access'
                LIMIT 1
            ];
            if (existingPS.isEmpty()) {
                leadAdminPermissionSet = new PermissionSet(
                    Name = 'RNG_Lead_Admin_Access',
                    Label = 'Lead Admin Access'
                );
                insert leadAdminPermissionSet;
            } else {
                leadAdminPermissionSet = existingPS[0];
            }

            // Assign permission set to admin user
            PermissionSetAssignment psa = new PermissionSetAssignment(
                AssigneeId = adminUser.Id,
                PermissionSetId = leadAdminPermissionSet.Id
            );
            insert psa;

            // Create test account
            testAccount = RI_TestUtility.createAccount('Test Account');
            testAccount.VRNA__Referral_Source__c = 'Renegade Website';
            testAccount.VRNA__Email__c = 'test@example.com';
            testAccount.Phone = '555-1234';
            testAccount.VRNA__Cell_Phone__c = '555-5678';
            testAccount.ShippingStateCode = 'GA';
            insert testAccount;

            // Create Lead Bank policy
            leadBankPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Pre-Qualification', false);
            leadBankPolicy.Creation_Source__c = 'Lead Bank';
            leadBankPolicy.VRNA__Department__c = 'Personal';
            leadBankPolicy.Lead_Assigned_To__c = assignedUser.Id;
            leadBankPolicy.VRNA__Primary_Producer__c = adminUser.Id; // Set required Primary Producer
            insert leadBankPolicy;

            // Create non-Lead Bank policy
            nonLeadBankPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Quoting', false);
            nonLeadBankPolicy.Creation_Source__c = 'Manual';
            nonLeadBankPolicy.VRNA__Primary_Producer__c = adminUser.Id; // Set required Primary Producer
            insert nonLeadBankPolicy;
        }
    }

    @IsTest
    static void testCheckLeadAdminAccessWithPermission() {
        User testUser = [SELECT Id FROM User WHERE Username LIKE 'unitTestUser%' LIMIT 1];
        System.runAs(testUser) {
            Test.startTest();
            Boolean hasAccess = RI_LeadBankPipelineController.checkLeadAdminAccess();
            Test.stopTest();

            System.assertEquals(true, hasAccess, 'Admin user should have Lead Admin Access');
        }
    }

    @IsTest
    static void testCheckLeadAdminAccessWithoutPermission() {
        User testUser = [SELECT Id FROM User WHERE Username LIKE 'regularuser%' LIMIT 1];
        System.runAs(testUser) {
            Test.startTest();
            Boolean hasAccess = RI_LeadBankPipelineController.checkLeadAdminAccess();
            Test.stopTest();

            System.assertEquals(false, hasAccess, 'Regular user should not have Lead Admin Access');
        }
    }

    @IsTest
    static void testGetLeadBankPipelineDataSuccess() {
        User testUser = [SELECT Id FROM User WHERE Username LIKE 'unitTestUser%' LIMIT 1];
        System.runAs(testUser) {
            RI_LeadBankPipelineExtractorDto params = new RI_LeadBankPipelineExtractorDto();
            params.limitSize = 10;
            params.offsetSize = 0;
            params.sortBy = 'CreatedDate';
            params.sortDirection = 'DESC';

            Test.startTest();
            List<VRNA__Policy__c> results = RI_LeadBankPipelineController.getLeadBankPipelineData(
                params,
                'unassigned',
                true
            );
            Test.stopTest();

            System.assertNotEquals(null, results, 'Results should not be null');
        }
    }

    @IsTest
    static void testGetLeadBankPipelineDataNullParams() {
        User testUser = [SELECT Id FROM User WHERE Username LIKE 'unitTestUser%' LIMIT 1];
        System.runAs(testUser) {
            Test.startTest();
            try {
                RI_LeadBankPipelineController.getLeadBankPipelineData(null, 'unassigned', true);
                System.assert(false, 'Should have thrown exception');
            } catch (AuraHandledException e) {
                // Accept any AuraHandledException for null params
                System.assert(true, 'Exception thrown as expected: ' + e.getMessage());
            } catch (Exception e) {
                System.assert(true, 'Exception thrown as expected: ' + e.getMessage());
            }
            Test.stopTest();
        }
    }

    @IsTest
    static void testGetLeadBankPipelineCountsSuccess() {
        User testUser = [SELECT Id FROM User WHERE Username LIKE 'unitTestUser%' LIMIT 1];
        System.runAs(testUser) {
            RI_LeadBankPipelineExtractorDto params = new RI_LeadBankPipelineExtractorDto();
            params.limitSize = 10;
            params.offsetSize = 0;

            Test.startTest();
            Integer count = RI_LeadBankPipelineController.getLeadBankPipelineCounts(
                params,
                'unassigned',
                true
            );
            Test.stopTest();

            System.assertNotEquals(null, count, 'Count should not be null');
            System.assert(count >= 0, 'Count should be non-negative');
        }
    }

    @IsTest
    static void testAssignLeadSuccess() {
        User testUser = [SELECT Id FROM User WHERE Username LIKE 'unitTestUser%' LIMIT 1];
        System.runAs(testUser) {
            VRNA__Policy__c policy = [
                SELECT Id
                FROM VRNA__Policy__c
                WHERE Creation_Source__c = 'Lead Bank'
                LIMIT 1
            ];
            User assignToUser = [SELECT Id FROM User WHERE Username LIKE 'assigneduser%' LIMIT 1];

            RI_LeadBankPipelineController.AssignLeadParams params = new RI_LeadBankPipelineController.AssignLeadParams();
            params.policyId = policy.Id;
            params.assignedToUserId = assignToUser.Id;
            params.assignType = 'assign';
            params.assignWindowDate = Date.today();

            Test.startTest();
            Boolean result = RI_LeadBankPipelineController.assignLead(params);
            Test.stopTest();

            System.assertEquals(true, result, 'Assignment should succeed');
        }
    }

    @IsTest
    static void testAssignLeadReassign() {
        User testUser = [SELECT Id FROM User WHERE Username LIKE 'unitTestUser%' LIMIT 1];
        System.runAs(testUser) {
            VRNA__Policy__c policy = [
                SELECT Id
                FROM VRNA__Policy__c
                WHERE Creation_Source__c = 'Lead Bank'
                LIMIT 1
            ];
            User assignToUser = [SELECT Id FROM User WHERE Username LIKE 'assigneduser%' LIMIT 1];

            // First create a Lead_Bank__c record for re-assignment
            Lead_Bank__c leadBank = new Lead_Bank__c();
            leadBank.Policy__c = policy.Id;
            leadBank.Lead_Assigned_To__c = assignToUser.Id;
            leadBank.Lead_Status__c = 'Unclaimed';
            insert leadBank;

            RI_LeadBankPipelineController.AssignLeadParams params = new RI_LeadBankPipelineController.AssignLeadParams();
            params.policyId = policy.Id;
            params.assignedToUserId = assignToUser.Id;
            params.assignType = 're-assign';
            params.assignWindowDate = Date.today().addDays(7);

            Test.startTest();
            Boolean result = RI_LeadBankPipelineController.assignLead(params);
            Test.stopTest();

            System.assertEquals(true, result, 'Re-assignment should succeed');
        }
    }

    @IsTest
    static void testAssignLeadNullParams() {
        User testUser = [SELECT Id FROM User WHERE Username LIKE 'unitTestUser%' LIMIT 1];
        System.runAs(testUser) {
            Test.startTest();
            try {
                RI_LeadBankPipelineController.assignLead(null);
                System.assert(false, 'Should have thrown exception');
            } catch (AuraHandledException e) {
                // Accept any AuraHandledException for null params
                System.assert(true, 'Exception thrown as expected: ' + e.getMessage());
            } catch (Exception e) {
                System.assert(true, 'Exception thrown as expected: ' + e.getMessage());
            }
            Test.stopTest();
        }
    }

    @IsTest
    static void testAssignLeadNonLeadBankPolicy() {
        User testUser = [SELECT Id FROM User WHERE Username LIKE 'unitTestUser%' LIMIT 1];
        System.runAs(testUser) {
            VRNA__Policy__c policy = [
                SELECT Id
                FROM VRNA__Policy__c
                WHERE Creation_Source__c != 'Lead Bank'
                LIMIT 1
            ];
            User assignToUser = [SELECT Id FROM User WHERE Username LIKE 'assigneduser%' LIMIT 1];

            RI_LeadBankPipelineController.AssignLeadParams params = new RI_LeadBankPipelineController.AssignLeadParams();
            params.policyId = policy.Id;
            params.assignedToUserId = assignToUser.Id;
            params.assignType = 'assign';
            params.assignWindowDate = Date.today();

            Test.startTest();
            try {
                RI_LeadBankPipelineController.assignLead(params);
                System.assert(false, 'Should have thrown exception');
            } catch (AuraHandledException e) {
                // Accept any AuraHandledException for non-Lead Bank policy
                System.assert(true, 'Exception thrown as expected: ' + e.getMessage());
            } catch (Exception e) {
                System.assert(true, 'Exception thrown as expected: ' + e.getMessage());
            }
            Test.stopTest();
        }
    }

    @IsTest
    static void testClaimLeadNotAssignedToUser() {
        User testUser = [SELECT Id FROM User WHERE Username LIKE 'regularuser%' LIMIT 1];
        User adminUser = [SELECT Id FROM User WHERE Username LIKE 'unitTestUser%' LIMIT 1];
        Id policyId;
        
        // Query policy as admin
        System.runAs(adminUser) {
            VRNA__Policy__c policy = [
                SELECT Id
                FROM VRNA__Policy__c
                WHERE Creation_Source__c = 'Lead Bank'
                LIMIT 1
            ];
            policyId = policy.Id;
        }

        System.runAs(testUser) {
            Test.startTest();
            try {
                RI_LeadBankPipelineController.claimLead(policyId);
                System.assert(false, 'Should have thrown exception');
            } catch (AuraHandledException e) {
                // Accept any AuraHandledException for permission/assignment errors
                System.assert(true, 'Exception thrown as expected: ' + e.getMessage());
            } catch (Exception e) {
                System.assert(true, 'Exception thrown as expected: ' + e.getMessage());
            }
            Test.stopTest();
        }
    }

    @IsTest
    static void testClaimLeadNonLeadBankPolicy() {
        User testUser = [SELECT Id FROM User WHERE Username LIKE 'assigneduser%' LIMIT 1];
        User adminUser = [SELECT Id FROM User WHERE Username LIKE 'unitTestUser%' LIMIT 1];
        Id policyId;
        
        // Query policy as admin
        System.runAs(adminUser) {
            VRNA__Policy__c policy = [
                SELECT Id
                FROM VRNA__Policy__c
                WHERE Creation_Source__c != 'Lead Bank'
                LIMIT 1
            ];
            policyId = policy.Id;
        }

        System.runAs(testUser) {
            Test.startTest();
            try {
                RI_LeadBankPipelineController.claimLead(policyId);
                System.assert(false, 'Should have thrown exception');
            } catch (AuraHandledException e) {
                // Accept any AuraHandledException for non-Lead Bank policy
                System.assert(true, 'Exception thrown as expected: ' + e.getMessage());
            } catch (Exception e) {
                System.assert(true, 'Exception thrown as expected: ' + e.getMessage());
            }
            Test.stopTest();
        }
    }

    @IsTest
    static void testClaimLeadSuccess() {
        User adminUser = [SELECT Id FROM User WHERE Username LIKE 'unitTestUser%' LIMIT 1];
        User assignedUser = [SELECT Id FROM User WHERE Username LIKE 'assigneduser%' LIMIT 1];
        Id policyId;
        
        System.runAs(adminUser) {
            // Get Lead Bank policy
            VRNA__Policy__c policy = [
                SELECT Id
                FROM VRNA__Policy__c
                WHERE Creation_Source__c = 'Lead Bank'
                LIMIT 1
            ];
            policyId = policy.Id;
            
            // Ensure policy is assigned to admin user
            policy.Lead_Assigned_To__c = adminUser.Id;
            update policy;
            
            // Set Account Manager checkbox on admin user
            adminUser.VRNA__Account_Manager__c = true;
            update adminUser;
            
            // Create Employee Account for admin user
            Account adminEmpAccount = RI_TestUtility.createEmployeeAccount('Admin Emp', adminUser.Id);
            adminEmpAccount.Agency__c = 'Renegade Insurance LLC';
            adminEmpAccount.VRNA__Account_Manager__c = adminUser.Id;
            adminEmpAccount.CL_Account_Manager__c = adminUser.Id;
            insert adminEmpAccount;
        }

        System.runAs(adminUser) {
            Test.startTest();
            Boolean result = RI_LeadBankPipelineController.claimLead(policyId);
            Test.stopTest();

            System.assertEquals(true, result, 'Claim should succeed');
            
            // Verify policy ownership was updated
            VRNA__Policy__c updatedPolicy = [
                SELECT OwnerId, Lead_Assigned_To__c
                FROM VRNA__Policy__c
                WHERE Id = :policyId
            ];
            System.assertEquals(adminUser.Id, updatedPolicy.OwnerId, 'Policy Owner should be updated to admin');
        }
    }

    @IsTest
    static void testAssignLeadExceptionHandling() {
        User adminUser = [SELECT Id FROM User WHERE Username LIKE 'unitTestUser%' LIMIT 1];
        User assignedUser = [SELECT Id FROM User WHERE Username LIKE 'assigneduser%' LIMIT 1];
        
        System.runAs(adminUser) {
            VRNA__Policy__c policy = [
                SELECT Id
                FROM VRNA__Policy__c
                WHERE Creation_Source__c = 'Lead Bank'
                LIMIT 1
            ];

            RI_LeadBankPipelineController.AssignLeadParams params = new RI_LeadBankPipelineController.AssignLeadParams();
            params.policyId = policy.Id;
            params.assignedToUserId = assignedUser.Id;
            params.assignType = 'assign';
            params.assignWindowDate = Date.today();

            // Delete the policy to cause an exception when trying to update
            delete policy;

            Test.startTest();
            try {
                RI_LeadBankPipelineController.assignLead(params);
                System.assert(false, 'Should have thrown exception');
            } catch (AuraHandledException e) {
                // Accept any AuraHandledException for error handling
                System.assert(true, 'Exception thrown as expected: ' + e.getMessage());
            } catch (Exception e) {
                System.assert(true, 'Exception thrown as expected: ' + e.getMessage());
            }
            Test.stopTest();
        }
    }

    @IsTest
    static void testClaimLeadExceptionHandling() {
        User adminUser = [SELECT Id FROM User WHERE Username LIKE 'unitTestUser%' LIMIT 1];
        Id policyId;
        
        System.runAs(adminUser) {
            VRNA__Policy__c policy = [
                SELECT Id
                FROM VRNA__Policy__c
                WHERE Creation_Source__c = 'Lead Bank'
                LIMIT 1
            ];
            policyId = policy.Id;
            
            // Delete the policy to cause an exception
            delete policy;
        }

        System.runAs(adminUser) {
            Test.startTest();
            try {
                RI_LeadBankPipelineController.claimLead(policyId);
                System.assert(false, 'Should have thrown exception');
            } catch (AuraHandledException e) {
                // Accept any AuraHandledException for error handling
                System.assert(true, 'Exception thrown as expected: ' + e.getMessage());
            } catch (Exception e) {
                System.assert(true, 'Exception thrown as expected: ' + e.getMessage());
            }
            Test.stopTest();
        }
    }
}