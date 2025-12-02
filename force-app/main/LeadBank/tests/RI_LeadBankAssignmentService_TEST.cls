/**
 * @description Test class for RI_LeadBankAssignmentService
 * @author Lead Bank Team
 * @date 2025
 */
@IsTest
private class RI_LeadBankAssignmentService_TEST {
    private static User adminUser;
    private static User assignedUser;
    private static Account testAccount;
    private static VRNA__Policy__c leadBankPolicy;
    private static VRNA__Policy__c nonLeadBankPolicy;

    @TestSetup
    static void setupTestData() {
        adminUser = RI_TestUtility.createAdminUser();

        Profile standardProfile = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        assignedUser = RI_TestUtility.createUser('Assigned', 'User', standardProfile.Id);
        assignedUser.Id = null;
        assignedUser.Username = 'assigneduser' + DateTime.now().getTime() + '@test.com';
        assignedUser.Email = 'assigneduser@test.com';
        insert assignedUser;

        System.runAs(adminUser) {
            testAccount = RI_TestUtility.createAccount('Test Account');
            testAccount.VRNA__Referral_Source__c = 'Renegade Website';
            insert testAccount;

            leadBankPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Pre-Qualification', false);
            leadBankPolicy.Creation_Source__c = 'Lead Bank';
            leadBankPolicy.VRNA__Department__c = 'Personal';
            leadBankPolicy.VRNA__Policy_Type__c = 'Homeowners';
            leadBankPolicy.VRNA__Policy_Issuing_State_picklist__c = 'GA';
            leadBankPolicy.VRNA__Target_Premium__c = 1000;
            leadBankPolicy.VRNA__Primary_Producer__c = adminUser.Id; // Set required Primary Producer
            insert leadBankPolicy;

            nonLeadBankPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Quoting', false);
            nonLeadBankPolicy.Creation_Source__c = 'Manual';
            nonLeadBankPolicy.VRNA__Primary_Producer__c = adminUser.Id; // Set required Primary Producer
            insert nonLeadBankPolicy;
        }
    }

    @IsTest
    static void testValidatePolicyUpdateAccessSuccess() {
        User testUser = [SELECT Id FROM User WHERE Username LIKE 'unitTestUser%' LIMIT 1];
        System.runAs(testUser) {
            Test.startTest();
            try {
                RI_LeadBankAssignmentService.validatePolicyUpdateAccess();
                System.assert(true, 'Should not throw exception');
            } catch (Exception e) {
                System.assert(false, 'Should not throw exception: ' + e.getMessage());
            }
            Test.stopTest();
        }
    }

    @IsTest
    static void testValidateLeadAssignedToFieldAccessSuccess() {
        User testUser = [SELECT Id FROM User WHERE Username LIKE 'unitTestUser%' LIMIT 1];
        System.runAs(testUser) {
            Test.startTest();
            try {
                RI_LeadBankAssignmentService.validateLeadAssignedToFieldAccess();
                System.assert(true, 'Should not throw exception');
            } catch (Exception e) {
                System.assert(false, 'Should not throw exception: ' + e.getMessage());
            }
            Test.stopTest();
        }
    }

    @IsTest
    static void testGetPolicyForAssignmentSuccess() {
        User testUser = [SELECT Id FROM User WHERE Username LIKE 'unitTestUser%' LIMIT 1];
        System.runAs(testUser) {
            VRNA__Policy__c policy = [
                SELECT Id
                FROM VRNA__Policy__c
                WHERE Creation_Source__c = 'Lead Bank'
                LIMIT 1
            ];

            Test.startTest();
            VRNA__Policy__c result = RI_LeadBankAssignmentService.getPolicyForAssignment(policy.Id);
            Test.stopTest();

            System.assertNotEquals(null, result, 'Policy should be retrieved');
            System.assertEquals(policy.Id, result.Id, 'Should return correct policy');
        }
    }

    @IsTest
    static void testVerifyLeadBankPolicySuccess() {
        User testUser = [SELECT Id FROM User WHERE Username LIKE 'unitTestUser%' LIMIT 1];
        System.runAs(testUser) {
            VRNA__Policy__c policy = [
                SELECT Id, Creation_Source__c
                FROM VRNA__Policy__c
                WHERE Creation_Source__c = 'Lead Bank'
                LIMIT 1
            ];

            Test.startTest();
            try {
                RI_LeadBankAssignmentService.verifyLeadBankPolicy(policy);
                System.assert(true, 'Should not throw exception');
            } catch (Exception e) {
                System.assert(false, 'Should not throw exception: ' + e.getMessage());
            }
            Test.stopTest();
        }
    }

    @IsTest
    static void testVerifyLeadBankPolicyFailure() {
        User testUser = [SELECT Id FROM User WHERE Username LIKE 'unitTestUser%' LIMIT 1];
        System.runAs(testUser) {
            VRNA__Policy__c policy = [
                SELECT Id, Creation_Source__c
                FROM VRNA__Policy__c
                WHERE Creation_Source__c != 'Lead Bank'
                LIMIT 1
            ];

            Test.startTest();
            try {
                RI_LeadBankAssignmentService.verifyLeadBankPolicy(policy);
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
    static void testProcessAssignmentAssign() {
        User testUser = [SELECT Id FROM User WHERE Username LIKE 'unitTestUser%' LIMIT 1];
        System.runAs(testUser) {
            VRNA__Policy__c policy = [
                SELECT Id, VRNA__Policy_Type__c, VRNA__Policy_Issuing_State_picklist__c,
                       VRNA__Target_Premium__c, VRNA__Department__c
                FROM VRNA__Policy__c
                WHERE Creation_Source__c = 'Lead Bank'
                LIMIT 1
            ];
            User assignToUser = [SELECT Id FROM User WHERE Username LIKE 'assigneduser%' LIMIT 1];

            RI_LeadBankAssignmentService.AssignmentParams params = new RI_LeadBankAssignmentService.AssignmentParams();
            params.policyId = policy.Id;
            params.assignedToUserId = assignToUser.Id;
            params.assignType = 'assign';
            params.assignWindowDate = Date.today();

            Test.startTest();
            RI_LeadBankAssignmentService.processAssignment(policy, params);
            Test.stopTest();

            // Verify Lead_Bank__c record was created
            List<Lead_Bank__c> leadBanks = [
                SELECT Id, Policy__c, Lead_Assigned_To__c
                FROM Lead_Bank__c
                WHERE Policy__c = :policy.Id
            ];
            System.assertEquals(1, leadBanks.size(), 'Lead Bank record should be created');
            System.assertEquals(assignToUser.Id, leadBanks[0].Lead_Assigned_To__c, 'Should be assigned to correct user');
        }
    }

    @IsTest
    static void testProcessAssignmentReassign() {
        User testUser = [SELECT Id FROM User WHERE Username LIKE 'unitTestUser%' LIMIT 1];
        System.runAs(testUser) {
            VRNA__Policy__c policy = [
                SELECT Id
                FROM VRNA__Policy__c
                WHERE Creation_Source__c = 'Lead Bank'
                LIMIT 1
            ];
            User assignToUser = [SELECT Id FROM User WHERE Username LIKE 'assigneduser%' LIMIT 1];

            // Create existing Lead_Bank__c record
            Lead_Bank__c leadBank = new Lead_Bank__c();
            leadBank.Policy__c = policy.Id;
            leadBank.Lead_Assigned_To__c = assignToUser.Id;
            leadBank.Lead_Status__c = 'Unclaimed';
            leadBank.Assign_Window__c = Date.today();
            insert leadBank;

            User newAssignedUser = RI_TestUtility.createUser('New', 'User', [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1].Id);
            newAssignedUser.Id = null;
            newAssignedUser.Username = 'newuser' + DateTime.now().getTime() + '@test.com';
            insert newAssignedUser;

            RI_LeadBankAssignmentService.AssignmentParams params = new RI_LeadBankAssignmentService.AssignmentParams();
            params.policyId = policy.Id;
            params.assignedToUserId = newAssignedUser.Id;
            params.assignType = 're-assign';
            params.assignWindowDate = Date.today().addDays(7);

            Test.startTest();
            RI_LeadBankAssignmentService.processAssignment(policy, params);
            Test.stopTest();

            // Verify Lead_Bank__c record was updated
            Lead_Bank__c updatedLeadBank = [
                SELECT Id, Lead_Assigned_To__c, Assign_Window__c
                FROM Lead_Bank__c
                WHERE Id = :leadBank.Id
            ];
            System.assertEquals(newAssignedUser.Id, updatedLeadBank.Lead_Assigned_To__c, 'Should be reassigned to new user');
        }
    }

    @IsTest
    static void testHandleAssignSuccess() {
        User testUser = [SELECT Id FROM User WHERE Username LIKE 'unitTestUser%' LIMIT 1];
        System.runAs(testUser) {
            VRNA__Policy__c policy = [
                SELECT Id, VRNA__Policy_Type__c, VRNA__Policy_Issuing_State_picklist__c,
                       VRNA__Target_Premium__c, VRNA__Department__c
                FROM VRNA__Policy__c
                WHERE Creation_Source__c = 'Lead Bank'
                LIMIT 1
            ];
            User assignToUser = [SELECT Id FROM User WHERE Username LIKE 'assigneduser%' LIMIT 1];

            Test.startTest();
            Id leadBankId = RI_LeadBankAssignmentService.handleAssign(policy, assignToUser.Id, Date.today());
            Test.stopTest();

            System.assertNotEquals(null, leadBankId, 'Lead Bank ID should not be null');
            Lead_Bank__c leadBank = [
                SELECT Id, Policy__c, Lead_Assigned_To__c, Lead_Status__c, Assign_Window__c
                FROM Lead_Bank__c
                WHERE Id = :leadBankId
            ];
            System.assertEquals(policy.Id, leadBank.Policy__c, 'Should link to correct policy');
            System.assertEquals(assignToUser.Id, leadBank.Lead_Assigned_To__c, 'Should be assigned to correct user');
            System.assertEquals('Unclaimed', leadBank.Lead_Status__c, 'Status should be Unclaimed');
        }
    }

    @IsTest
    static void testHandleReassignSuccess() {
        User testUser = [SELECT Id FROM User WHERE Username LIKE 'unitTestUser%' LIMIT 1];
        System.runAs(testUser) {
            VRNA__Policy__c policy = [
                SELECT Id
                FROM VRNA__Policy__c
                WHERE Creation_Source__c = 'Lead Bank'
                LIMIT 1
            ];
            User assignToUser = [SELECT Id FROM User WHERE Username LIKE 'assigneduser%' LIMIT 1];

            // Create existing Lead_Bank__c record
            Lead_Bank__c leadBank = new Lead_Bank__c();
            leadBank.Policy__c = policy.Id;
            leadBank.Lead_Assigned_To__c = assignToUser.Id;
            leadBank.Lead_Status__c = 'Unclaimed';
            insert leadBank;

            User newAssignedUser = RI_TestUtility.createUser('New', 'User', [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1].Id);
            newAssignedUser.Id = null;
            newAssignedUser.Username = 'newuser' + DateTime.now().getTime() + '@test.com';
            insert newAssignedUser;

            Date newWindowDate = Date.today().addDays(7);

            Test.startTest();
            RI_LeadBankAssignmentService.handleReassign(policy.Id, newAssignedUser.Id, newWindowDate);
            Test.stopTest();

            Lead_Bank__c updatedLeadBank = [
                SELECT Id, Lead_Assigned_To__c, Assign_Window__c
                FROM Lead_Bank__c
                WHERE Id = :leadBank.Id
            ];
            System.assertEquals(newAssignedUser.Id, updatedLeadBank.Lead_Assigned_To__c, 'Should be reassigned to new user');
            System.assertEquals(newWindowDate, updatedLeadBank.Assign_Window__c, 'Assign window should be updated');
        }
    }
}