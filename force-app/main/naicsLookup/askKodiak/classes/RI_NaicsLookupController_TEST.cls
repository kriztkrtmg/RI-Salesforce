/**
 * @description       : Test class for RI_NaicsLookupController
 * @author            : Arijeet
 * @last modified on  : 05-30-2025
 **/
@isTest
private class RI_NaicsLookupController_TEST {
    private static final String TEST_ACCOUNT_NAME = 'Test Account for NAICS with Industry Title';
    private static final String TEST_NAICS_CODE = '101012';
    private static final String TEST_NAICS_DESCRIPTION = 'Test NAICS Description';
    private static final String TEST_NAICS_SIC = '1012';
    private static final String TEST_NAICS_INDUSTRY_TITLE = 'Test Industry Title';
    private static final String TEST_NAICS_CODE_2 = '101013';
    private static final String TEST_NAICS_DESCRIPTION_2 = 'Test Description 2';
    private static final String TEST_NAICS_SIC_2 = '1013';
    private static final String TEST_NAICS_INDUSTRY_TITLE_2 = 'Test Industry Title 2';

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
            Account testAccount = RI_TestUtility.createAccount(TEST_ACCOUNT_NAME);
            insert testAccount;

            // Create test Policy
            vrna__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, null, false);
            testPolicy.Name = 'Test Policy for NAICS';
            insert testPolicy;

            // Create test NAICS code
            Business_NAICS_Code__c testNAICLookup = new Business_NAICS_Code__c(
                NAICS_Code__c = TEST_NAICS_CODE,
                NAICS_Description__c = TEST_NAICS_DESCRIPTION,
                NAICS_SIC__c = TEST_NAICS_SIC,
                Industry_Title__c = TEST_NAICS_INDUSTRY_TITLE,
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
        return [SELECT Id FROM Account WHERE Name = :TEST_ACCOUNT_NAME LIMIT 1];
    }

    private static vrna__Policy__c getTestPolicy() {
        return [
            SELECT Id, vrna__Account__c
            FROM vrna__Policy__c
            WHERE vrna__Account__r.name = :TEST_ACCOUNT_NAME
            LIMIT 1
        ];
    }

    private static Business_NAICS_Code__c getTestNaics() {
        return [
            SELECT Id, NAICS_Code__c, NAICS_Description__c, NAICS_SIC__c, Industry_Title__c
            FROM Business_NAICS_Code__c
            WHERE
                NAICS_Code__c = :TEST_NAICS_CODE
                AND Industry_Title__c = :TEST_NAICS_INDUSTRY_TITLE
                AND Is_Active__c = TRUE
            LIMIT 1
        ];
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
            request.nationalIndustryTitle = testNaics.Industry_Title__c;
            RI_NaicsLookupController.updateAccountNaics(request);
            Test.stopTest();

            Account updated = [
                SELECT
                    Business_NAICS_Code__c,
                    Business_NAICS_Text__c,
                    Business_NAICS_Code__r.Industry_Title__c,
                    Business_NAICS_Code__r.NAICS_Code__c,
                    Business_NAICS_Code__r.NAICS_Description__c,
                    Business_NAICS_Code__r.NAICS_SIC__c
                FROM Account
                WHERE Id = :testAccount.Id
            ];
            System.assertEquals(testNaics.Id, updated.Business_NAICS_Code__c, 'NAICS code should be set on Account');
            System.assertEquals(
                testNaics.NAICS_Code__c + ' - ' + testNaics.NAICS_Description__c + ' - ' + testNaics.Industry_Title__c,
                updated.Business_NAICS_Text__c,
                'NAICS text should be set on Account'
            );
            System.assertEquals(
                testNaics.Industry_Title__c,
                updated.Business_NAICS_Code__r.Industry_Title__c,
                'Industry title should be set on Account'
            );
            System.assertEquals(
                testNaics.NAICS_Code__c,
                updated.Business_NAICS_Code__r.NAICS_Code__c,
                'NAICS code should be set on Account'
            );
            System.assertEquals(
                testNaics.NAICS_Description__c,
                updated.Business_NAICS_Code__r.NAICS_Description__c,
                'NAICS description should be set on Account'
            );
            System.assertEquals(
                testNaics.NAICS_SIC__c,
                updated.Business_NAICS_Code__r.NAICS_SIC__c,
                'NAICS SIC should be set on Account'
            );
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
            request.nationalIndustryTitle = testNaics.Industry_Title__c;
            RI_NaicsLookupController.updateAccountNaics(request);
            Test.stopTest();

            Account updated = [
                SELECT
                    Business_NAICS_Code__c,
                    Business_NAICS_Text__c,
                    Business_NAICS_Code__r.Industry_Title__c,
                    Business_NAICS_Code__r.NAICS_Code__c,
                    Business_NAICS_Code__r.NAICS_Description__c,
                    Business_NAICS_Code__r.NAICS_SIC__c
                FROM Account
                WHERE Id = :testPolicy.vrna__Account__c
            ];

            System.assertEquals(testNaics.Id, updated.Business_NAICS_Code__c, 'NAICS code should be set on Account');
            System.assertEquals(
                testNaics.NAICS_Code__c + ' - ' + testNaics.NAICS_Description__c + ' - ' + testNaics.Industry_Title__c,
                updated.Business_NAICS_Text__c,
                'NAICS text should be set on Account'
            );
            System.assertEquals(
                testNaics.Industry_Title__c,
                updated.Business_NAICS_Code__r.Industry_Title__c,
                'Industry title should be set on Account'
            );
            System.assertEquals(
                testNaics.NAICS_Code__c,
                updated.Business_NAICS_Code__r.NAICS_Code__c,
                'NAICS code should be set on Account'
            );
            System.assertEquals(
                testNaics.NAICS_Description__c,
                updated.Business_NAICS_Code__r.NAICS_Description__c,
                'NAICS description should be set on Account'
            );
            System.assertEquals(
                testNaics.NAICS_SIC__c,
                updated.Business_NAICS_Code__r.NAICS_SIC__c,
                'NAICS SIC should be set on Account'
            );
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
                request.nationalIndustryTitle = testNaics.Industry_Title__c;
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
        request.naicsCode = TEST_NAICS_CODE_2;
        request.naicsDescription = TEST_NAICS_DESCRIPTION_2;
        request.sicCode = TEST_NAICS_SIC_2;
        request.nationalIndustryTitle = TEST_NAICS_INDUSTRY_TITLE_2;
        User testUser = getTestUser();
        System.runAs(testUser) {
            Test.startTest();
            RI_NaicsLookupController.updateAccountNaics(request);
            Test.stopTest();
        }

        // Verify the new NAICS code was created
        Business_NAICS_Code__c newCode = [
            SELECT Id, NAICS_Code__c, NAICS_Description__c, NAICS_SIC__c, Is_Active__c, Industry_Title__c
            FROM Business_NAICS_Code__c
            WHERE
                NAICS_Code__c = :TEST_NAICS_CODE_2
                AND NAICS_Description__c = :TEST_NAICS_DESCRIPTION_2
                AND NAICS_SIC__c = :TEST_NAICS_SIC_2
                AND Industry_Title__c = :TEST_NAICS_INDUSTRY_TITLE_2
                AND Is_Active__c = TRUE
            LIMIT 1
        ];

        System.assertEquals(request.naicsCode, newCode.NAICS_Code__c, 'NAICS code should match');
        System.assertEquals(request.naicsDescription, newCode.NAICS_Description__c, 'Description should match');
        System.assertEquals(request.sicCode, newCode.NAICS_SIC__c, 'SIC code should match');
        System.assertEquals(request.nationalIndustryTitle, newCode.Industry_Title__c, 'Industry title should match');
        System.assertEquals(true, newCode.Is_Active__c, 'Code should be active');

        // Verify the account was updated with the new NAICS code
        Account updatedAccount = [
            SELECT
                Business_NAICS_Code__c,
                Business_NAICS_Text__c,
                Business_NAICS_Code__r.Industry_Title__c,
                Business_NAICS_Code__r.NAICS_Code__c,
                Business_NAICS_Code__r.NAICS_Description__c,
                Business_NAICS_Code__r.NAICS_SIC__c
            FROM Account
            WHERE Id = :testAccount.Id
        ];
        System.assertEquals(
            newCode.Id,
            updatedAccount.Business_NAICS_Code__c,
            'Account should be linked to the new NAICS code'
        );
        System.assertEquals(
            newCode.NAICS_Code__c + ' - ' + newCode.NAICS_Description__c + ' - ' + newCode.Industry_Title__c,
            updatedAccount.Business_NAICS_Text__c,
            'NAICS text should be set on Account'
        );
        System.assertEquals(
            newCode.Industry_Title__c,
            updatedAccount.Business_NAICS_Code__r.Industry_Title__c,
            'Industry title should be set on Account'
        );
        System.assertEquals(
            newCode.NAICS_Code__c,
            updatedAccount.Business_NAICS_Code__r.NAICS_Code__c,
            'NAICS code should be set on Account'
        );
        System.assertEquals(
            newCode.NAICS_Description__c,
            updatedAccount.Business_NAICS_Code__r.NAICS_Description__c,
            'NAICS description should be set on Account'
        );
        System.assertEquals(
            newCode.NAICS_SIC__c,
            updatedAccount.Business_NAICS_Code__r.NAICS_SIC__c,
            'NAICS SIC should be set on Account'
        );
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
                System.assert(ex.getMessage() != null, 'Expected exception was thrown: ' + ex.getMessage());
            }
            Test.stopTest();
        }
    }
}
