/**
 * @description       : Test class for RI_NaicsLookupController
 * @author            : Arijeet
 * @last modified on  : 05-29-2025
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
            
            // Create test Policy
            vrna__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, null, false);
            testPolicy.Name = 'Test Policy for NAICS';
            insert testPolicy;
            
            // Create test NAICS code
            Business_NAICS_Code__c testNAICLookup = new Business_NAICS_Code__c(
                NAICS_Code__c = '101010',
                NAICS_Description__c = 'Test NAICS Description',
                NAICS_SIC__c = '1010',
                Is_Active__c = true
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

    private static vrna__Policy__c getTestPolicy() {
        return [SELECT Id, vrna__Account__c FROM vrna__Policy__c WHERE vrna__Account__r.name = 'Test Account for NAICS' LIMIT 1];
    }

    private static Business_NAICS_Code__c getTestNaics() {
        return [SELECT Id, NAICS_Code__c, NAICS_Description__c, NAICS_SIC__c
                FROM Business_NAICS_Code__c 
                WHERE NAICS_Code__c = '101010' 
                LIMIT 1];
    }

    @isTest
    static void testUpdateAccountNaicsWithAccess() {
        User testUser = getTestUser();
        Account testAccount = getTestAccount();
        Business_NAICS_Code__c testNaics = getTestNaics();
        System.runAs(testUser) {
            Test.startTest();
            RI_NaicsLookupController.NaicsUpdateRequest request = new RI_NaicsLookupController.NaicsUpdateRequest();
            request.recordId = testAccount.Id;
            request.naicsCode = testNaics.NAICS_Code__c;
            request.naicsDescription = testNaics.NAICS_Description__c;
            request.sicCode = testNaics.NAICS_SIC__c;
            RI_NaicsLookupController.updateAccountNaics(request);
            Test.stopTest();

            Account updated = [SELECT Business_NAICS_Code__c, Business_NAICS_Text__c FROM Account WHERE Id = :testAccount.Id];
            System.assertEquals(testNaics.Id, updated.Business_NAICS_Code__c, 'NAICS code should be set on Account');
            System.assertEquals(testNaics.NAICS_Code__c + ' - ' + testNaics.NAICS_Description__c, updated.Business_NAICS_Text__c, 'NAICS text should be set on Account');
        }
    }

    @isTest
    static void testUpdateAccountNaicsFromPolicy() {
        User testUser = getTestUser();
        vrna__Policy__c testPolicy = getTestPolicy();
        Business_NAICS_Code__c testNaics = getTestNaics();
        System.runAs(testUser) {
            Test.startTest();
            RI_NaicsLookupController.NaicsUpdateRequest request = new RI_NaicsLookupController.NaicsUpdateRequest();
            request.recordId = testPolicy.Id;
            request.naicsCode = testNaics.NAICS_Code__c;
            request.naicsDescription = testNaics.NAICS_Description__c;
            request.sicCode = testNaics.NAICS_SIC__c;
            RI_NaicsLookupController.updateAccountNaics(request);
            Test.stopTest();

            Account updated = [SELECT Business_NAICS_Code__c, Business_NAICS_Text__c 
                             FROM Account 
                             WHERE Id = :testPolicy.vrna__Account__c];
            System.assertEquals(testNaics.Id, updated.Business_NAICS_Code__c, 'NAICS code should be set on Account');
            System.assertEquals(testNaics.NAICS_Code__c + ' - ' + testNaics.NAICS_Description__c, 
                              updated.Business_NAICS_Text__c, 'NAICS text should be set on Account');
        }
    }

    @isTest
    static void testUpdateAccountNaicsRecordNotFound() {
        User testUser = getTestUser();
        Business_NAICS_Code__c testNaics = getTestNaics();
        System.runAs(testUser) {
            Test.startTest();
            try {
                RI_NaicsLookupController.NaicsUpdateRequest request = new RI_NaicsLookupController.NaicsUpdateRequest();
                request.recordId = RI_TestUtility.getFakeId(Account.SObjectType);
                request.naicsCode = testNaics.NAICS_Code__c;
                request.naicsDescription = testNaics.NAICS_Description__c;
                request.sicCode = testNaics.NAICS_SIC__c;
                RI_NaicsLookupController.updateAccountNaics(request);
                System.assert(false, 'Should have thrown AuraHandledException');
            } catch (AuraHandledException ex) {
                System.Assert.isNotNull(ex.getMessage(), 'Should throw error for missing Account');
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
    static void testGetAskKodiakCredsMissingCredsPermission() {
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
        request.recordId = testAccount.Id;
        request.naicsCode = '101011';
        request.naicsDescription = 'Test Description';
        request.sicCode = '1011';
        User testUser = getTestUser();
        System.runAs(testUser) {
            Test.startTest();
            RI_NaicsLookupController.updateAccountNaics(request);
            Test.stopTest();
        }

        // Verify the new NAICS code was created
        Business_NAICS_Code__c newCode = [
            SELECT Id, NAICS_Code__c, NAICS_Description__c, NAICS_SIC__c, Is_Active__c
            FROM Business_NAICS_Code__c
            WHERE NAICS_Code__c = '101011'
            AND NAICS_Description__c = 'Test Description'
            AND NAICS_SIC__c = '1011'
            LIMIT 1
        ];

        System.assertEquals('101011', newCode.NAICS_Code__c, 'NAICS code should match');
        System.assertEquals('Test Description', newCode.NAICS_Description__c, 'Description should match');
        System.assertEquals('1011', newCode.NAICS_SIC__c, 'SIC code should match');
        System.assertEquals(true, newCode.Is_Active__c, 'Code should be active');

        // Verify the account was updated with the new NAICS code
        Account updatedAccount = [SELECT Id, Business_NAICS_Code__c, Business_NAICS_Text__c FROM Account WHERE Id = :testAccount.Id];
        System.assertEquals(newCode.Id, updatedAccount.Business_NAICS_Code__c, 'Account should be linked to the new NAICS code');
        System.assertEquals(newCode.NAICS_Code__c + ' - ' + newCode.NAICS_Description__c, updatedAccount.Business_NAICS_Text__c, 'NAICS text should be set on Account');
    }

    @isTest
    static void testGetAskKodiakCredsMissingCreds() {
        // Delete all RI_AskKodiak_Creds__c records to simulate missing creds
        delete [SELECT Id FROM RI_AskKodiak_Creds__c WHERE API_Key__c = 'key123'];
        User testUser = getTestUser();
        System.runAs(testUser) {
            Test.startTest();
            try {
                RI_NaicsLookupController.getAskKodiakCreds();
                System.assert(false, 'Expected AuraHandledException was not thrown');
            } catch (AuraHandledException ex) {
                System.Assert.isNotNull(ex.getMessage(), 'Should throw for missing creds');
            }
            Test.stopTest();
        }
    }


    @isTest
    static void testUpdateAccountNaicsDmlException() {
        User testUser = getTestUser();
        Account testAccount = getTestAccount();
        VRNA__Policy__c testPolicy = getTestPolicy();
        Business_NAICS_Code__c testNaics = getTestNaics();
        System.runAs(testUser) {
            // Delete Policy and Account to cause DML failure
            delete testPolicy;
            delete testAccount;

            Test.startTest();
            try {
                RI_NaicsLookupController.NaicsUpdateRequest request = new RI_NaicsLookupController.NaicsUpdateRequest();
                request.recordId = testAccount.Id;
                request.naicsCode = testNaics.NAICS_Code__c;
                request.naicsDescription = testNaics.NAICS_Description__c;
                request.sicCode = testNaics.NAICS_SIC__c;
                RI_NaicsLookupController.updateAccountNaics(request);
                System.assert(false, 'Should have thrown an exception');
            } catch (Exception ex) {
                System.assert(true, 'Caught expected exception for DML failure');
            }
            Test.stopTest();
        }
    }
}