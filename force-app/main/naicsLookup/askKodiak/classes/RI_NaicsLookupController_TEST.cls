/**
 * @description       : Test class for RI_NaicsLookupController
 * @author            : Arijeet
 * @last modified on  : 05-22-2025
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
            Account testAccount = RI_TestUtility.createAccount('Test Account for NAICS');
            insert testAccount;
            
            // Create test NAICS code
            VRNA__SIC_NAICS_Code__c testNAICLookup = new VRNA__SIC_NAICS_Code__c(
                Name = '101010', 
                VRNA__Description__c = 'Test NAICS Description',
                VRNA__Cross_Reference__c = '1010',
                VRNA__Code_Type__c = 'NAICS'
            );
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
        return [SELECT Id FROM Account WHERE Name = 'Test Account for NAICS' LIMIT 1];
    }

    private static VRNA__SIC_NAICS_Code__c getTestNaics() {
        return [SELECT Id, Name, VRNA__Description__c, VRNA__Cross_Reference__c 
                FROM VRNA__SIC_NAICS_Code__c 
                WHERE Name = '101010' 
                LIMIT 1];
    }

    @isTest
    static void testUpdateAccountNaicsWithAccess() {
        User testUser = getTestUser();
        Account testAccount = getTestAccount();
        VRNA__SIC_NAICS_Code__c testNaics = getTestNaics();
        System.runAs(testUser) {
            Test.startTest();
            RI_NaicsLookupController.NaicsUpdateRequest request = new RI_NaicsLookupController.NaicsUpdateRequest();
            request.accountId = testAccount.Id;
            request.naicsCode = testNaics.Name;
            request.naicsDescription = testNaics.VRNA__Description__c;
            request.sicCode = testNaics.VRNA__Cross_Reference__c;
            RI_NaicsLookupController.updateAccountNaics(request);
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
                RI_NaicsLookupController.NaicsUpdateRequest request = new RI_NaicsLookupController.NaicsUpdateRequest();
                request.accountId = RI_TestUtility.getFakeId(Account.SObjectType);
                request.naicsCode = testNaics.Name;
                request.naicsDescription = testNaics.VRNA__Description__c;
                request.sicCode = testNaics.VRNA__Cross_Reference__c;
                RI_NaicsLookupController.updateAccountNaics(request);
                System.assert(false, 'Should have thrown AuraHandledException');
            } catch (AuraHandledException ex) {
                System.Assert.isNotNull(ex.getMessage(), 'Should throw error for missing Account');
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
                RI_NaicsLookupController.NaicsUpdateRequest request = new RI_NaicsLookupController.NaicsUpdateRequest();
                request.accountId = testAccount.Id;
                request.naicsCode = testNaics.Name;
                request.naicsDescription = testNaics.VRNA__Description__c;
                request.sicCode = testNaics.VRNA__Cross_Reference__c;
                RI_NaicsLookupController.updateAccountNaics(request);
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

    @IsTest
    static void testUpdateAccountNaicsWithNewCode() {
        // Create test data
        Account testAccount = getTestAccount();

        // Create request with new NAICS code
        RI_NaicsLookupController.NaicsUpdateRequest request = new RI_NaicsLookupController.NaicsUpdateRequest();
        request.accountId = testAccount.Id;
        request.naicsCode = '101011';
        request.naicsDescription = 'Test Description';
        request.sicCode = '1011';

        Test.startTest();
        RI_NaicsLookupController.updateAccountNaics(request);
        Test.stopTest();

        // Verify the new NAICS code was created
        VRNA__SIC_NAICS_Code__c newCode = [
            SELECT Id, Name, VRNA__Description__c, VRNA__Cross_Reference__c, VRNA__Unique_ID__c, VRNA__Code_Type__c
            FROM VRNA__SIC_NAICS_Code__c
            WHERE Name = '101011'
            AND VRNA__Description__c = 'Test Description'
            AND VRNA__Cross_Reference__c = '1011'
            LIMIT 1
        ];

        System.assertEquals('101011', newCode.Name, 'NAICS code should match');
        System.assertEquals('Test Description', newCode.VRNA__Description__c, 'Description should match');
        System.assertEquals('1011', newCode.VRNA__Cross_Reference__c, 'SIC code should match');
        System.assertEquals('NAICS - 101011', newCode.VRNA__Unique_ID__c, 'Unique ID should be formatted correctly');
        System.assertEquals('NAICS', newCode.VRNA__Code_Type__c, 'Code type should be NAICS');

        // Verify the account was updated with the new NAICS code
        Account updatedAccount = [SELECT Id, VRNA__NAICS_Code__c FROM Account WHERE Id = :testAccount.Id];
        System.assertEquals(newCode.Id, updatedAccount.VRNA__NAICS_Code__c, 'Account should be linked to the new NAICS code');
    }
}