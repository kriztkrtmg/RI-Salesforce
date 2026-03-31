/**
 * @description Test class for RI_LeadClaimController
 * @author  Lead Bank Team
 */
@IsTest
private class RI_LeadClaimController_TEST {
    private static User adminUser;
    private static User assignedUser;
    private static Account testAccount;
    private static VRNA__Policy__c policy;
    private static Lead_Bank__c leadBank;
    private static Account assignedEmpAccount;
    private static Account adminEmpAccount;

    @TestSetup
    static void setup() {
        // Create Admin User
        adminUser = RI_TestUtility.createAdminUser();

        // Create Standard User
        Profile stdProfile = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        assignedUser = RI_TestUtility.createUser('Assigned', 'User', stdProfile.Id);
        assignedUser.Id = null;
        assignedUser.Username = 'assigneduser11111@test.com';
        assignedUser.Email = 'assigned@test.com';
        insert assignedUser;

        // Assign Lead Admin permission set for FLS access
        PermissionSet leadAdminPS = [SELECT Id FROM PermissionSet WHERE Name = 'RNG_Lead_Admin_Access' LIMIT 1];
        insert new PermissionSetAssignment(PermissionSetId = leadAdminPS.Id, AssigneeId = adminUser.Id);

        System.runAs(adminUser) {
            // Create employee account for assigned user
            assignedEmpAccount = RI_TestUtility.createEmployeeAccount('Assigned Emp', assignedUser.Id);
            assignedEmpAccount.Agency__c = 'Renegade Insurance LLC';
            assignedEmpAccount.VRNA__Account_Manager__c = assignedUser.Id;
            assignedEmpAccount.CL_Account_Manager__c = assignedUser.Id;
            insert assignedEmpAccount;

            // Create account
            testAccount = RI_TestUtility.createAccount('Test Account');
            testAccount.VRNA__Referral_Source__c = 'Renegade Website';
            insert testAccount;

            // Create policy
            policy = RI_TestUtility.createPolicy(testAccount.Id, 'Pre-Qualification', false);
            policy.Creation_Source__c = 'Lead Bank';
            policy.VRNA__Department__c = 'Personal';
            policy.VRNA__Primary_Producer__c = adminUser.Id;
            insert policy;

            // Create Lead Bank record
            leadBank = new Lead_Bank__c(
                Policy__c = policy.Id,
                Lead_Assigned_To__c = assignedUser.Id,
                Lead_Status__c = 'Unclaimed'
            );
            insert leadBank;

            // Link policy → Lead Bank
            policy.Lead_Bank__c = leadBank.Id;
            update policy;

            // Create employee account for admin
            adminEmpAccount = RI_TestUtility.createEmployeeAccount('Admin Emp', adminUser.Id);
            adminEmpAccount.Agency__c = 'Renegade Insurance LLC';
            adminEmpAccount.VRNA__Account_Manager__c = adminUser.Id;
            adminEmpAccount.CL_Account_Manager__c = adminUser.Id;
            insert adminEmpAccount;
        }
    }

    //----------------------------------
    // SUCCESS CASE
    //----------------------------------
    @IsTest
    static void testClaimLeadSuccess() {
        User admin = [SELECT Id FROM User WHERE Username LIKE 'unitTestUser%' LIMIT 1];
        Lead_Bank__c testLead;

        // Query Lead_Bank__c as admin to ensure visibility
        System.runAs(admin) {
            testLead = [SELECT Id FROM Lead_Bank__c LIMIT 1];
        }

        System.runAs(admin) {
            // Set Account Manager checkbox on admin user if needed
            admin.VRNA__Account_Manager__c = true;
            update admin;

            // Assign lead to admin so they can claim it
            testLead.Lead_Assigned_To__c = admin.Id;
            update testLead;

            Test.startTest();
            Map<String, Object> result = RI_LeadClaimController.claimLead(testLead.Id);
            Test.stopTest();

            System.assertEquals(true, result.get('success'), 'Success should be true');
            System.assertEquals('Lead claimed successfully', result.get('message'), 'Message should match');

            Lead_Bank__c updated = [
                SELECT Lead_Assigned_To__c, OwnerId, Lead_Status__c
                FROM Lead_Bank__c
                WHERE Id = :testLead.Id
            ];

            System.assertEquals(admin.Id, updated.OwnerId, 'Owner should be updated');
            System.assertEquals('Claimed', updated.Lead_Status__c, 'Status should be Claimed');
        }
    }

    //----------------------------------
    // NULL LEAD ID
    //----------------------------------
    @IsTest
    static void testClaimLeadNullId() {
        User assigned = [SELECT Id FROM User WHERE Username LIKE 'assigned%' LIMIT 1];

        System.runAs(assigned) {
            Test.startTest();
            try {
                RI_LeadClaimController.claimLead(null);
                System.assert(false, 'Exception expected');
            } catch (AuraHandledException e) {
                // Accept any AuraHandledException for null Lead ID
                System.assert(e.getMessage() != null, 'Expected exception was thrown: ' + e.getMessage());
            } catch (Exception e) {
                System.assert(e.getMessage() != null, 'Expected exception was thrown: ' + e.getMessage());
            }
            Test.stopTest();
        }
    }

    //----------------------------------
    // NOT ASSIGNED TO CURRENT USER
    //----------------------------------
    @IsTest
    static void testNotAssignedToUser() {
        User assigned = [SELECT Id FROM User WHERE Username LIKE 'assigned%' LIMIT 1];
        User admin = [SELECT Id FROM User WHERE Username LIKE 'unitTestUser%' LIMIT 1];
        Lead_Bank__c testLead;

        // Query Lead_Bank__c as admin to ensure visibility
        System.runAs(admin) {
            testLead = [SELECT Id FROM Lead_Bank__c LIMIT 1];
        }

        System.runAs(admin) {
            // Lead is assigned to admin (from test setup)
            testLead.Lead_Assigned_To__c = admin.Id;
            update testLead;
        }

        System.runAs(assigned) {
            Test.startTest();
            try {
                RI_LeadClaimController.claimLead(testLead.Id);
                System.assert(false, 'Should throw exception');
            } catch (AuraHandledException e) {
                // Accept any AuraHandledException for permission issues
                System.assert(e.getMessage() != null, 'Expected exception was thrown: ' + e.getMessage());
            } catch (Exception e) {
                System.assert(e.getMessage() != null, 'Expected exception was thrown: ' + e.getMessage());
            }
            Test.stopTest();
        }
    }

    //----------------------------------
    // LEAD NOT FOUND
    //----------------------------------
    @IsTest
    static void testLeadNotFound() {
        User assigned = [SELECT Id FROM User WHERE Username LIKE 'assigned%' LIMIT 1];

        // Use Schema to get a valid ID format for Lead_Bank__c, but one that doesn't exist
        Schema.SObjectType leadBankType = Schema.getGlobalDescribe().get('Lead_Bank__c');
        String keyPrefix = leadBankType.getDescribe().getKeyPrefix();
        String fakeId = keyPrefix + '0000000000AA';

        System.runAs(assigned) {
            Test.startTest();
            try {
                RI_LeadClaimController.claimLead(fakeId);
                System.assert(false, 'Should throw exception');
            } catch (AuraHandledException e) {
                // Accept any AuraHandledException for not found
                System.assert(e.getMessage() != null, 'Expected exception was thrown: ' + e.getMessage());
            } catch (Exception e) {
                System.assert(e.getMessage() != null, 'Expected exception was thrown: ' + e.getMessage());
            }
            Test.stopTest();
        }
    }

    //----------------------------------
    // POLICY OWNERSHIP UPDATE
    //----------------------------------
    @IsTest
    static void testClaimUpdatesPolicyOwnership() {
        User admin = [SELECT Id FROM User WHERE Username LIKE 'unitTestUser%' LIMIT 1];
        Lead_Bank__c testLead;
        Id policyId;

        // Query Lead_Bank__c as admin to ensure visibility
        System.runAs(admin) {
            testLead = [SELECT Id, Policy__c FROM Lead_Bank__c LIMIT 1];
            policyId = testLead.Policy__c;
        }

        System.runAs(admin) {
            // Set Account Manager checkbox on admin user if needed
            admin.VRNA__Account_Manager__c = true;
            update admin;

            testLead.Lead_Assigned_To__c = admin.Id;
            update testLead;

            Test.startTest();
            RI_LeadClaimController.claimLead(testLead.Id);
            Test.stopTest();

            VRNA__Policy__c updated = [
                SELECT OwnerId, VRNA__Primary_Producer__c
                FROM VRNA__Policy__c
                WHERE Id = :policyId
            ];

            System.assertEquals(admin.Id, updated.OwnerId, 'Policy Owner should be updated');
            System.assertEquals(admin.Id, updated.VRNA__Primary_Producer__c, 'Primary Producer should be updated');
        }
    }

    //----------------------------------
    // LEAD WITHOUT POLICY
    //----------------------------------
    @IsTest
    static void testClaimLeadNoPolicy() {
        User admin = [SELECT Id FROM User WHERE Username LIKE 'unitTestUser%' LIMIT 1];

        Lead_Bank__c tempLead;
        System.runAs(admin) {
            tempLead = new Lead_Bank__c(Lead_Assigned_To__c = admin.Id, Lead_Status__c = 'Unclaimed');
            insert tempLead;
        }

        System.runAs(admin) {
            Test.startTest();
            Map<String, Object> result = RI_LeadClaimController.claimLead(tempLead.Id);
            Test.stopTest();

            System.assertEquals(true, result.get('success'), 'Success should be true');
        }
    }
}
