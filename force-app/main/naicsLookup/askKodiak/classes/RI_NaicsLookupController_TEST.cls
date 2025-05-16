/**
 * @description       : Test class for RI_NaicsLookupController
 * @author            : Arijeet
 * @last modified on  : 05-16-2025
**/
@isTest
private class RI_NaicsLookupController_TEST {
    @testSetup
    static void setup() {
        List<User> testUsers = new List<User>();

        // Create test user with RNG Producer profile
        Id profileId = [SELECT Id FROM Profile WHERE Name = 'RNG Producer'].Id;
        User user = RI_TestUtility.createUser('Test', 'UserA', profileId);
        user.Username = 'test.user.a@yopmail.com';
        user.Email = 'test.user.a@yopmail.com';
        user.Id = null;
        testUsers.add(user);

        // Create test user without permissions
        User userNoPerms = RI_TestUtility.createUser('Test', 'UserB', profileId);
        userNoPerms.Username = 'test.user.b@yopmail.com';
        userNoPerms.Email = 'test.user.b@yopmail.com';
        userNoPerms.Id = null;
        testUsers.add(userNoPerms);

        // Insert both users in a single DML operation
        insert testUsers;

        // 2. Assign the permission set (setup object)
        Id permSetId = [SELECT Id FROM PermissionSet WHERE Name = 'RNG_Minimal_Access_Permission_Set' LIMIT 1].Id;
        insert new PermissionSetAssignment(AssigneeId = user.Id, PermissionSetId = permSetId);
        
        // 3. Insert non-setup objects as the test user
        System.runAs(user) {
            // Create test Account
            Account testAccount = RI_TestUtility.createAccount('Test Account');
            insert testAccount;
            
            // Create test NAICS code
            VRNA__SIC_NAICS_Code__c testNAICLookup = new VRNA__SIC_NAICS_Code__c(Name = '123456', 
                VRNA__Description__c = 'Test NAICS Description');
            insert testNAICLookup;

            // Create the custom setting
            RI_AskKodiak_Creds__c creds = new RI_AskKodiak_Creds__c(
                SetupOwnerId = UserInfo.getOrganizationId(),
                API_Key__c = 'key123',
                API_Secret__c = 'secret456'
            );
            insert creds;
        }
    }

    // Helper to get test user
    private static User getTestUser() {
        return [SELECT Id FROM User WHERE Email = 'test.user.a@yopmail.com' LIMIT 1];
    }

    private static User getTestUserNoPerms() {
        return [SELECT Id FROM User WHERE Email = 'test.user.b@yopmail.com' LIMIT 1];
    }

    private static Account getTestAccount() {
        return [SELECT Id FROM Account WHERE Name = 'Test Account' LIMIT 1];
    }

    private static VRNA__SIC_NAICS_Code__c getTestNaics() {
        return [SELECT Id, Name FROM VRNA__SIC_NAICS_Code__c WHERE Name = '123456' LIMIT 1];
    }

    @isTest
    static void testUpdateAccountNaicsWithAccess() {
        User testUser = getTestUser();
        Account testAccount = getTestAccount();
        VRNA__SIC_NAICS_Code__c testNaics = getTestNaics();
        System.runAs(testUser) {
            Test.startTest();
            RI_NaicsLookupController.updateAccountNaics(testAccount.Id, testNaics.Name);
            Test.stopTest();

            Account updated = [SELECT VRNA__NAICS_Code__c FROM Account WHERE Id = :testAccount.Id];
            System.assertEquals(testNaics.Id, updated.VRNA__NAICS_Code__c, 'NAICS code should be set on Account');
        }
    }

    @isTest
    static void testUpdateAccountNaicsAccountNotFound() {
        User testUser = getTestUser();
        VRNA__SIC_NAICS_Code__c testNaics = getTestNaics();
        System.runAs(testUser) {
            Test.startTest();
            try {
                RI_NaicsLookupController.updateAccountNaics(
                    RI_TestUtility.getFakeId(Account.SObjectType), testNaics.Name);
                System.assert(false, 'Should have thrown AuraHandledException');
            } catch (AuraHandledException ex) {
                System.Assert.isNotNull(ex.getMessage(), 'Should throw error for missing Account');
            }
            Test.stopTest();
        }
    }

    @isTest
    static void testUpdateAccountNaicsNaicsCodeNotFound() {
        User testUser = getTestUser();
        Account testAccount = getTestAccount();
        System.runAs(testUser) {
            Test.startTest();
            try {
                RI_NaicsLookupController.updateAccountNaics(testAccount.Id, 'DOESNOTEXIST');
                System.assert(false, 'Should have thrown AuraHandledException');
            } catch (AuraHandledException ex) {
                System.Assert.isNotNull(ex.getMessage(), 'Should throw for missing NAICS code');
            }
            Test.stopTest();
        }
    }

    @isTest
    static void testUpdateAccountNaicsDmlException() {
        User testUser = getTestUser();
        Account testAccount = getTestAccount();
        VRNA__SIC_NAICS_Code__c testNaics = getTestNaics();
        System.runAs(testUser) {
            // Delete Account to cause DML failure
            delete testAccount;

            Test.startTest();
            try {
                RI_NaicsLookupController.updateAccountNaics(testAccount.Id, testNaics.Name);
                System.assert(false, 'Should have thrown an exception');
            } catch (Exception ex) {
                System.assert(true, 'Caught expected exception for DML failure');
            }
            Test.stopTest();
        }
    }

    @isTest
    static void testGetAskKodiakCredsWithAccess() {
        User testUser = getTestUser();
        System.runAs(testUser) {
            Test.startTest();
            Map<String, String> result = RI_NaicsLookupController.getAskKodiakCreds();
            Test.stopTest();

            System.assertEquals('key123', result.get('apiKey'), 'API key should match');
            System.assertEquals('secret456', result.get('apiSecret'), 'API secret should match');
        }
    }

    @isTest
    static void testGetAskKodiakCredsMissingCreds() {
        User testUserNoPerms = getTestUserNoPerms();
        System.runAs(testUserNoPerms) {
            Test.startTest();
            try {
                RI_NaicsLookupController.getAskKodiakCreds();
                System.assert(false, 'Should have thrown AuraHandledException');
            } catch (AuraHandledException ex) {
                System.Assert.isNotNull(ex.getMessage(), 'Should throw for missing creds');
            }
            Test.stopTest();
        }
    }
}