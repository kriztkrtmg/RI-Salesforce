/**
 * @description Test class for RI_CommAutomationTaskAssignee
 * @author Binod Mishra
 * @date 2025
 */
@IsTest
private class RI_CommAutomationTaskAssignee_TEST {
    @TestSetup
    static void setupTestData() {
        // Create test queue
        Group testQueue = new Group(Name = 'Test Task Queue', Type = 'Queue');
        insert testQueue;

        // Create test account
        Account testAccount = new Account(Name = 'Test Account', Automated_Insured_Communication__c = true);
        insert testAccount;

        // Create test contact
        Contact testContact = new Contact(
            AccountId = testAccount.Id,
            FirstName = 'Test',
            LastName = 'Contact',
            Email = 'test@example.com'
        );
        insert testContact;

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

        // Create test policy with account manager and CSR
        VRNA__Policy__c testPolicy = new VRNA__Policy__c(
            Name = 'Test Policy',
            VRNA__Account__c = testAccount.Id,
            VRNA__Primary_Producer__c = producerUser.Id,
            VRNA__Account_Manager__c = accountManagerUser.Id,
            Customer_Service_Representative__c = csrUser.Id,
            OwnerId = UserInfo.getUserId()
        );
        insert testPolicy;
    }

    @IsTest
    static void testGetTaskAssigneeWithRecordOwner() {
        VRNA__Policy__c policy = [SELECT Id, OwnerId FROM VRNA__Policy__c LIMIT 1];
        Map<String, Object> bulkData = new Map<String, Object>();

        Test.startTest();
        Id assigneeId = RI_CommAutomationTaskAssignee.getTaskAssignee(policy, 'Record Owner', null, bulkData);
        Test.stopTest();

        System.assertEquals(policy.OwnerId, assigneeId, 'Should return record owner as assignee');
    }

    @IsTest
    static void testGetTaskAssigneeWithPrimaryProducer() {
        VRNA__Policy__c policy = [SELECT Id, VRNA__Primary_Producer__c FROM VRNA__Policy__c LIMIT 1];
        User producerUser = [SELECT Id FROM User WHERE LastName = 'Producer' LIMIT 1];

        Map<String, Object> bulkData = new Map<String, Object>();
        Map<Id, User> producerUserMap = new Map<Id, User>();
        producerUserMap.put(producerUser.Id, producerUser);
        bulkData.put('producerUserMap', producerUserMap);

        Test.startTest();
        Id assigneeId = RI_CommAutomationTaskAssignee.getTaskAssignee(policy, 'Primary Producer', null, bulkData);
        Test.stopTest();

        System.assertEquals(producerUser.Id, assigneeId, 'Should return primary producer as assignee');
    }

    @IsTest
    static void testGetTaskAssigneeWithAccountManager() {
        VRNA__Policy__c policy = [SELECT Id, VRNA__Account_Manager__c, VRNA__Account__c FROM VRNA__Policy__c LIMIT 1];
        User accountManagerUser = [SELECT Id FROM User WHERE LastName = 'AccountManager' LIMIT 1];

        Map<String, Object> bulkData = new Map<String, Object>();
        Map<Id, User> accountManagerUserMap = new Map<Id, User>();
        accountManagerUserMap.put(policy.VRNA__Account_Manager__c, accountManagerUser);
        bulkData.put('accountManagerUserMap', accountManagerUserMap);

        Test.startTest();
        Id assigneeId = RI_CommAutomationTaskAssignee.getTaskAssignee(policy, 'Account Manager', null, bulkData);
        Test.stopTest();

        System.assertEquals(accountManagerUser.Id, assigneeId, 'Should return account manager as assignee');
    }

    @IsTest
    static void testGetTaskAssigneeWithCSR() {
        VRNA__Policy__c policy = [SELECT Id, Customer_Service_Representative__c FROM VRNA__Policy__c LIMIT 1];
        User csrUser = [SELECT Id FROM User WHERE LastName = 'CSR' LIMIT 1];

        Map<String, Object> bulkData = new Map<String, Object>();
        Map<Id, User> csrUserMap = new Map<Id, User>();
        csrUserMap.put(policy.Customer_Service_Representative__c, csrUser);
        bulkData.put('csrUserMap', csrUserMap);

        Test.startTest();
        Id assigneeId = RI_CommAutomationTaskAssignee.getTaskAssignee(policy, 'CSR', null, bulkData);
        Test.stopTest();

        System.assertEquals(csrUser.Id, assigneeId, 'Should return CSR as assignee');
    }

    @IsTest
    static void testGetTaskAssigneeWithQueue() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];
        Group testQueue = [SELECT Id FROM Group WHERE Name = 'Test Task Queue' LIMIT 1];
        Map<String, Object> bulkData = new Map<String, Object>();

        Test.startTest();
        Id assigneeId = RI_CommAutomationTaskAssignee.getTaskAssignee(policy, 'Queue', 'Test_Task_Queue', bulkData);
        Test.stopTest();

        System.assertEquals(testQueue.Id, assigneeId, 'Should return queue as assignee');
    }

    @IsTest
    static void testGetTaskAssigneeWithSpecificUser() {
        VRNA__Policy__c policy = [SELECT Id, OwnerId FROM VRNA__Policy__c LIMIT 1];
        User producerUser = [SELECT Id FROM User WHERE LastName = 'Producer' LIMIT 1];

        // Verify producer user exists
        System.assertNotEquals(null, producerUser.Id, 'Producer user should exist for testing');

        Map<String, Object> bulkData = new Map<String, Object>();

        Test.startTest();
        Id assigneeId = RI_CommAutomationTaskAssignee.getTaskAssignee(policy, 'Specific User', null, bulkData);
        Test.stopTest();

        // Since Specific User is mapped to RecordOwnerResolver, it should return the record owner
        System.assertEquals(policy.OwnerId, assigneeId, 'Should return record owner for specific user (fallback)');
    }

    @IsTest
    static void testGetTaskAssigneeWithInvalidAssigneeType() {
        VRNA__Policy__c policy = [SELECT Id, OwnerId FROM VRNA__Policy__c LIMIT 1];
        Map<String, Object> bulkData = new Map<String, Object>();

        Test.startTest();
        Id assigneeId = RI_CommAutomationTaskAssignee.getTaskAssignee(policy, 'Invalid Type', null, bulkData);
        Test.stopTest();

        // Should fallback to record owner for invalid assignee type
        System.assertEquals(
            policy.OwnerId,
            assigneeId,
            'Should return record owner for invalid assignee type (fallback)'
        );
    }

    @IsTest
    static void testGetTaskAssigneeWithNullBulkData() {
        VRNA__Policy__c policy = [SELECT Id, OwnerId FROM VRNA__Policy__c LIMIT 1];

        Test.startTest();
        Id assigneeId = RI_CommAutomationTaskAssignee.getTaskAssignee(policy, 'Record Owner', null, null);
        Test.stopTest();

        System.assertEquals(policy.OwnerId, assigneeId, 'Should handle null bulk data gracefully');
    }

    @IsTest
    static void testGetTaskAssigneeWithEmptyBulkData() {
        VRNA__Policy__c policy = [SELECT Id, VRNA__Primary_Producer__c FROM VRNA__Policy__c LIMIT 1];
        Map<String, Object> bulkData = new Map<String, Object>();

        Test.startTest();
        Id assigneeId = RI_CommAutomationTaskAssignee.getTaskAssignee(policy, 'Primary Producer', null, bulkData);
        Test.stopTest();

        System.assertEquals(null, assigneeId, 'Should return null when bulk data is empty');
    }

    @IsTest
    static void testRecordOwnerResolver() {
        VRNA__Policy__c policy = [SELECT Id, OwnerId FROM VRNA__Policy__c LIMIT 1];
        Map<String, Object> bulkData = new Map<String, Object>();

        Test.startTest();
        RI_CommAutomationTaskAssignee.RecordOwnerResolver resolver = new RI_CommAutomationTaskAssignee.RecordOwnerResolver();
        Id assigneeId = resolver.resolve(policy, bulkData);
        Test.stopTest();

        System.assertEquals(policy.OwnerId, assigneeId, 'Record owner resolver should return record owner');
    }

    @IsTest
    static void testPrimaryProducerResolver() {
        VRNA__Policy__c policy = [SELECT Id, VRNA__Primary_Producer__c FROM VRNA__Policy__c LIMIT 1];
        User producerUser = [SELECT Id FROM User WHERE LastName = 'Producer' LIMIT 1];

        Map<String, Object> bulkData = new Map<String, Object>();
        Map<Id, User> producerUserMap = new Map<Id, User>();
        producerUserMap.put(producerUser.Id, producerUser);
        bulkData.put('producerUserMap', producerUserMap);

        Test.startTest();
        RI_CommAutomationTaskAssignee.PrimaryProducerResolver resolver = new RI_CommAutomationTaskAssignee.PrimaryProducerResolver();
        Id assigneeId = resolver.resolve(policy, bulkData);
        Test.stopTest();

        System.assertEquals(producerUser.Id, assigneeId, 'Primary producer resolver should return primary producer');
    }

    @IsTest
    static void testAccountManagerResolver() {
        VRNA__Policy__c policy = [SELECT Id, VRNA__Account_Manager__c, VRNA__Account__c FROM VRNA__Policy__c LIMIT 1];
        User accountManagerUser = [SELECT Id FROM User WHERE LastName = 'AccountManager' LIMIT 1];

        Map<String, Object> bulkData = new Map<String, Object>();
        Map<Id, User> accountManagerUserMap = new Map<Id, User>();
        accountManagerUserMap.put(policy.VRNA__Account_Manager__c, accountManagerUser);
        bulkData.put('accountManagerUserMap', accountManagerUserMap);

        Test.startTest();
        RI_CommAutomationTaskAssignee.AccountManagerResolver resolver = new RI_CommAutomationTaskAssignee.AccountManagerResolver();
        Id assigneeId = resolver.resolve(policy, bulkData);
        Test.stopTest();

        System.assertEquals(
            accountManagerUser.Id,
            assigneeId,
            'Account manager resolver should return account manager'
        );
    }

    @IsTest
    static void testCSRResolver() {
        VRNA__Policy__c policy = [SELECT Id, Customer_Service_Representative__c FROM VRNA__Policy__c LIMIT 1];
        User csrUser = [SELECT Id FROM User WHERE LastName = 'CSR' LIMIT 1];

        Map<String, Object> bulkData = new Map<String, Object>();
        Map<Id, User> csrUserMap = new Map<Id, User>();
        csrUserMap.put(policy.Customer_Service_Representative__c, csrUser);
        bulkData.put('csrUserMap', csrUserMap);

        Test.startTest();
        RI_CommAutomationTaskAssignee.CSRResolver resolver = new RI_CommAutomationTaskAssignee.CSRResolver();
        Id assigneeId = resolver.resolve(policy, bulkData);
        Test.stopTest();

        System.assertEquals(csrUser.Id, assigneeId, 'CSR resolver should return CSR');
    }

    @IsTest
    static void testQueueResolver() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];
        Group testQueue = [SELECT Id FROM Group WHERE Name = 'Test Task Queue' LIMIT 1];
        Map<String, Object> bulkData = new Map<String, Object>();

        Test.startTest();
        RI_CommAutomationTaskAssignee.QueueResolver resolver = new RI_CommAutomationTaskAssignee.QueueResolver(
            'Test_Task_Queue'
        );
        Id assigneeId = resolver.resolve(policy, bulkData);
        Test.stopTest();

        System.assertEquals(testQueue.Id, assigneeId, 'Queue resolver should return queue');
    }

    @IsTest
    static void testQueueResolverWithInvalidQueue() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];
        Map<String, Object> bulkData = new Map<String, Object>();

        Test.startTest();
        RI_CommAutomationTaskAssignee.QueueResolver resolver = new RI_CommAutomationTaskAssignee.QueueResolver(
            'InvalidQueue'
        );
        Id assigneeId = resolver.resolve(policy, bulkData);
        Test.stopTest();

        System.assertEquals(null, assigneeId, 'Queue resolver should return null for invalid queue');
    }
}
