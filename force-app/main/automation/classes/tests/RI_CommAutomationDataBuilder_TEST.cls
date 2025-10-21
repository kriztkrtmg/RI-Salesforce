/**
 * @description Test class for RI_CommAutomationDataBuilder
 * @author Binod Mishra
 * @date 2025
 */
@IsTest
private class RI_CommAutomationDataBuilder_TEST {
    @TestSetup
    static void setupTestData() {
        // Create test account
        Account testAccount = new Account(Name = 'Test Account', Automated_Insured_Communication__c = true);
        insert testAccount;

        // Create test users
        Profile producerProfile = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];

        User producerUser = new User(
            ProfileId = producerProfile.Id,
            LastName = 'Producer',
            Email = 'producer@example.com',
            Username = 'producer@example.com' + System.currentTimeMillis(),
            CompanyName = 'Test Company',
            Title = 'Producer',
            Alias = 'prod',
            TimeZoneSidKey = 'America/Los_Angeles',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US'
        );
        insert producerUser;

        User accountManagerUser = new User(
            ProfileId = producerProfile.Id,
            LastName = 'AccountManager',
            Email = 'am@example.com',
            Username = 'am@example.com' + System.currentTimeMillis(),
            CompanyName = 'Test Company',
            Title = 'Account Manager',
            Alias = 'am',
            TimeZoneSidKey = 'America/Los_Angeles',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            VRNA__Account_Manager__c = true
        );
        insert accountManagerUser;

        User csrUser = new User(
            ProfileId = producerProfile.Id,
            LastName = 'CSR',
            Email = 'csr@example.com',
            Username = 'csr@example.com' + System.currentTimeMillis(),
            CompanyName = 'Test Company',
            Title = 'CSR',
            Alias = 'csr',
            TimeZoneSidKey = 'America/Los_Angeles',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US'
        );
        insert csrUser;

        // Update account with account manager
        testAccount.VRNA__Account_Manager__c = accountManagerUser.Id;
        update testAccount;

        // Create test policy
        VRNA__Policy__c testPolicy = new VRNA__Policy__c(
            Name = 'Test Policy',
            VRNA__Account__c = testAccount.Id,
            VRNA__Primary_Producer__c = producerUser.Id,
            Customer_Service_Representative__c = csrUser.Id,
            OwnerId = UserInfo.getUserId()
        );
        insert testPolicy;

        // Create test automation
        Communication_Automation__c testAutomation = new Communication_Automation__c(
            Name = 'Test Automation',
            Target_Object__c = 'VRNA__Policy__c',
            Where_Clause__c = 'Id != null',
            Lifecycle_Stage__c = 'Onboarding',
            Schedule_Frequency__c = 'Daily',
            Execution_Time__c = DateTime.now().addDays(1),
            Is_Active__c = true
        );
        insert testAutomation;
    }

    @IsTest
    static void testCollectIdsFromScopeWithPolicy() {
        Communication_Automation__c automation = [SELECT Id, Target_Object__c FROM Communication_Automation__c LIMIT 1];
        VRNA__Policy__c policy = [
            SELECT
                Id,
                VRNA__Primary_Producer__c,
                VRNA__Account__c,
                Customer_Service_Representative__c,
                VRNA__Account_Manager__c
            FROM VRNA__Policy__c
            LIMIT 1
        ];
        List<sObject> scope = new List<sObject>{ policy };

        Test.startTest();
        RI_CommAutomationDataBuilder.BulkDataIds result = RI_CommAutomationDataBuilder.collectIdsFromScope(
            scope,
            automation
        );
        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return BulkDataIds object');
        System.assertNotEquals(0, result.producerIds.size(), 'Should collect producer IDs');
        System.assertEquals(
            0,
            result.accountManagerIds.size(),
            'Should not collect account manager IDs from Policy since Policy object does not have this field'
        );
        System.assertNotEquals(0, result.accountIds.size(), 'Should collect account IDs');
        System.assertNotEquals(0, result.csrIds.size(), 'Should collect CSR IDs');
    }

    @IsTest
    static void testCollectIdsFromScopeWithAccount() {
        Communication_Automation__c automation = [SELECT Id, Target_Object__c FROM Communication_Automation__c LIMIT 1];
        automation.Target_Object__c = 'Account';
        update automation;

        Account account = [
            SELECT Id, VRNA__Primary_Producer__c, VRNA__Account_Manager__c
            FROM Account
            LIMIT 1
        ];
        List<sObject> scope = new List<sObject>{ account };

        Test.startTest();
        RI_CommAutomationDataBuilder.BulkDataIds result = RI_CommAutomationDataBuilder.collectIdsFromScope(
            scope,
            automation
        );
        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return BulkDataIds object');
        System.assertNotEquals(0, result.accountIds.size(), 'Should collect account IDs');
        // Account records collect IDs from their own fields
        if (account.VRNA__Primary_Producer__c != null) {
            System.assertNotEquals(0, result.producerIds.size(), 'Should collect producer IDs from Account field');
        }
        if (account.VRNA__Account_Manager__c != null) {
            System.assertNotEquals(
                0,
                result.accountManagerIds.size(),
                'Should collect account manager IDs from Account field'
            );
        }
    }

    @IsTest
    static void testCollectIdsFromScopeWithEmptyScope() {
        Communication_Automation__c automation = [SELECT Id, Target_Object__c FROM Communication_Automation__c LIMIT 1];
        List<sObject> scope = new List<sObject>();

        Test.startTest();
        RI_CommAutomationDataBuilder.BulkDataIds result = RI_CommAutomationDataBuilder.collectIdsFromScope(
            scope,
            automation
        );
        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return BulkDataIds object');
        System.assertEquals(0, result.producerIds.size(), 'Should have empty producer IDs');
        System.assertEquals(0, result.accountManagerIds.size(), 'Should have empty account manager IDs');
        System.assertEquals(0, result.accountIds.size(), 'Should have empty account IDs');
        System.assertEquals(0, result.csrIds.size(), 'Should have empty CSR IDs');
    }

    @IsTest
    static void testCollectPolicyIds() {
        VRNA__Policy__c policy = [
            SELECT
                Id,
                VRNA__Primary_Producer__c,
                VRNA__Account__c,
                Customer_Service_Representative__c,
                VRNA__Account_Manager__c
            FROM VRNA__Policy__c
            LIMIT 1
        ];
        Set<Id> producerIds = new Set<Id>();
        Set<Id> accountManagerIds = new Set<Id>();
        Set<Id> accountIds = new Set<Id>();
        Set<Id> csrIds = new Set<Id>();

        Test.startTest();
        RI_CommAutomationDataBuilder.collectPolicyIds(policy, producerIds, accountManagerIds, accountIds, csrIds);
        Test.stopTest();

        System.assertNotEquals(0, producerIds.size(), 'Should collect producer ID');
        System.assertEquals(
            0,
            accountManagerIds.size(),
            'Should not collect account manager ID from Policy since Policy object does not have this field'
        );
        System.assertNotEquals(0, accountIds.size(), 'Should collect account ID');
        System.assertNotEquals(0, csrIds.size(), 'Should collect CSR ID');
    }

    @IsTest
    static void testCollectAccountIds() {
        Account account = [
            SELECT Id, VRNA__Primary_Producer__c, VRNA__Account_Manager__c
            FROM Account
            LIMIT 1
        ];
        Set<Id> producerIds = new Set<Id>();
        Set<Id> accountManagerIds = new Set<Id>();
        Set<Id> accountIds = new Set<Id>();
        Set<Id> csrIds = new Set<Id>();

        Test.startTest();
        RI_CommAutomationDataBuilder.collectAccountIds(account, producerIds, accountManagerIds, accountIds, csrIds);
        Test.stopTest();

        // Verify account ID is collected
        System.assertNotEquals(0, accountIds.size(), 'Should collect account ID');
        System.assert(accountIds.contains(account.Id), 'Should contain the account ID');

        // Verify producer ID is collected if it exists on the account
        if (account.VRNA__Primary_Producer__c != null) {
            System.assertNotEquals(0, producerIds.size(), 'Should collect producer ID from Account field');
            System.assert(producerIds.contains(account.VRNA__Primary_Producer__c), 'Should contain the producer ID');
        }

        // Verify account manager ID is collected if it exists on the account
        if (account.VRNA__Account_Manager__c != null) {
            System.assertNotEquals(0, accountManagerIds.size(), 'Should collect account manager ID from Account field');
            System.assert(
                accountManagerIds.contains(account.VRNA__Account_Manager__c),
                'Should contain the account manager ID'
            );
        }

        // CSR is not collected from Account records (Account doesn't have CSR field)
        System.assertEquals(0, csrIds.size(), 'Should not collect CSR IDs from Account records');
    }

    @IsTest
    static void testBuildProducerUserMap() {
        User producerUser = [SELECT Id FROM User WHERE LastName = 'Producer' LIMIT 1];
        Set<Id> producerIds = new Set<Id>{ producerUser.Id };

        Test.startTest();
        Map<Id, User> result = RI_CommAutomationUserBuilder.buildProducerUserMap(producerIds);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return producer user map');
        System.assertNotEquals(0, result.size(), 'Should have producer user in map');
        System.assertEquals(producerUser.Id, result.get(producerUser.Id).Id, 'Should map correct producer user');
    }

    @IsTest
    static void testBuildAccountManagerUserMap() {
        User accountManagerUser = [SELECT Id FROM User WHERE LastName = 'AccountManager' LIMIT 1];
        Set<Id> accountManagerIds = new Set<Id>{ accountManagerUser.Id };

        Test.startTest();
        Map<Id, User> result = RI_CommAutomationUserBuilder.buildAccountManagerUserMap(accountManagerIds);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return account manager user map');
        System.assertNotEquals(0, result.size(), 'Should have account manager user in map');
        System.assertEquals(
            accountManagerUser.Id,
            result.get(accountManagerUser.Id).Id,
            'Should map correct account manager user'
        );
    }

    @IsTest
    static void testBuildCSRUserMap() {
        User csrUser = [SELECT Id FROM User WHERE LastName = 'CSR' LIMIT 1];
        Set<Id> csrIds = new Set<Id>{ csrUser.Id };

        Test.startTest();
        Map<Id, User> result = RI_CommAutomationUserBuilder.buildCSRUserMap(csrIds);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return CSR user map');
        System.assertNotEquals(0, result.size(), 'Should have CSR user in map');
        System.assertEquals(csrUser.Id, result.get(csrUser.Id).Id, 'Should map correct CSR user');
    }

    @IsTest
    static void testBuildProducerUserMapWithEmptySet() {
        Set<Id> producerIds = new Set<Id>();

        Test.startTest();
        Map<Id, User> result = RI_CommAutomationUserBuilder.buildProducerUserMap(producerIds);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return empty producer user map');
        System.assertEquals(0, result.size(), 'Should have empty map');
    }

    @IsTest
    static void testBuildAccountManagerUserMapWithEmptySet() {
        Set<Id> accountManagerIds = new Set<Id>();

        Test.startTest();
        Map<Id, User> result = RI_CommAutomationUserBuilder.buildAccountManagerUserMap(accountManagerIds);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return empty account manager user map');
        System.assertEquals(0, result.size(), 'Should have empty map');
    }

    @IsTest
    static void testBuildCSRUserMapWithEmptySet() {
        Set<Id> csrIds = new Set<Id>();

        Test.startTest();
        Map<Id, User> result = RI_CommAutomationUserBuilder.buildCSRUserMap(csrIds);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return empty CSR user map');
        System.assertEquals(0, result.size(), 'Should have empty map');
    }

    @IsTest
    static void testBulkDataIdsConstructor() {
        Set<Id> producerIds = new Set<Id>();
        Set<Id> accountManagerIds = new Set<Id>();
        Set<Id> accountIds = new Set<Id>();
        Set<Id> csrIds = new Set<Id>();
        Set<Id> emailTemplateIds = new Set<Id>();

        Test.startTest();
        RI_CommAutomationDataBuilder.BulkDataIds result = new RI_CommAutomationDataBuilder.BulkDataIds(
            producerIds,
            accountManagerIds,
            accountIds,
            csrIds,
            emailTemplateIds,
            new Set<Id>()
        );
        Test.stopTest();

        System.assertNotEquals(null, result, 'Should create BulkDataIds object');
        System.assertEquals(producerIds, result.producerIds, 'Should set producer IDs');
        System.assertEquals(accountManagerIds, result.accountManagerIds, 'Should set account manager IDs');
        System.assertEquals(accountIds, result.accountIds, 'Should set account IDs');
        System.assertEquals(csrIds, result.csrIds, 'Should set CSR IDs');
    }
}
