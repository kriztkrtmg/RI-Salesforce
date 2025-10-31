/**
 * @description Test class for RI_SMSMessageResolver
 * @author Binod Mishra
 * @date 2025
 */
@isTest
private class RI_SMSMessageResolver_TEST {
    /**
     * @description Tests getting account ID from Account record
     */
    @isTest
    static void testGetAccountIdForRecordAccount() {
        // Create test data
        Account testAccount = new Account(Name = 'Test Account');
        insert testAccount;

        Map<String, Object> bulkData = new Map<String, Object>();

        // Test
        Test.startTest();
        Id accountId = RI_SMSMessageResolver.getAccountIdForRecord(testAccount, bulkData);
        Test.stopTest();

        // Verify
        Assert.areEqual(testAccount.Id, accountId, 'Should return account ID');
    }

    /**
     * @description Tests getting account ID from Policy record
     */
    @isTest
    static void testGetAccountIdForRecordPolicy() {
        // Create test data
        Account testAccount = new Account(Name = 'Test Account');
        insert testAccount;

        VRNA__Policy__c testPolicy = new VRNA__Policy__c(Name = 'Test Policy', VRNA__Account__c = testAccount.Id);
        insert testPolicy;

        Map<String, Object> bulkData = new Map<String, Object>();

        // Test
        Test.startTest();
        Id accountId = RI_SMSMessageResolver.getAccountIdForRecord(testPolicy, bulkData);
        Test.stopTest();

        // Verify
        Assert.areEqual(testAccount.Id, accountId, 'Should return account ID from policy');
    }

    /**
     * @description Tests resolving SMS message with merge fields
     */
    @isTest
    static void testGetResolvedSMSMessageNormal() {
        // Create test data
        Account testAccount = new Account(Name = 'Test Account');
        insert testAccount;

        VRNA__Policy__c testPolicy = new VRNA__Policy__c(
            Name = 'Test Policy',
            VRNA__Account__c = testAccount.Id,
            VRNA__Policy_Number__c = 'POL-12345'
        );
        insert testPolicy;

        SMS_Template__c template = new SMS_Template__c(
            Name = 'Test SMS Template',
            Body__c = 'Hello {!Account.Name}, your policy {!VRNA__Policy__c.VRNA__Policy_Number__c}'
        );
        insert template;

        SMS_Automation__c smsAuto = new SMS_Automation__c(
            SMS_Template__c = template.Id,
            Recipient_Type__c = 'Contact Mobile'
        );

        // Prepare bulk data
        Map<Id, SMS_Template__c> smsTemplateMap = new Map<Id, SMS_Template__c>();
        smsTemplateMap.put(template.Id, template);

        Map<Id, Account> accountMap = new Map<Id, Account>();
        accountMap.put(testAccount.Id, testAccount);

        Map<String, Object> bulkData = new Map<String, Object>();
        bulkData.put('smsTemplateMap', smsTemplateMap);
        bulkData.put('accountMap', accountMap);

        // Test
        Test.startTest();
        String resolvedMessage = RI_SMSMessageResolver.getResolvedSMSMessage(testPolicy, smsAuto, bulkData);
        Test.stopTest();

        // Verify
        Assert.isNotNull(resolvedMessage, 'Should return resolved message');
        Assert.isTrue(resolvedMessage.contains('Test Account'), 'Should contain account name');
        Assert.isTrue(resolvedMessage.contains('POL-12345'), 'Should contain policy number');
    }

    /**
     * @description Tests with missing template
     */
    @isTest
    static void testGetResolvedSMSMessageMissingTemplate() {
        // Create test data
        Account testAccount = new Account(Name = 'Test Account');
        insert testAccount;

        SMS_Automation__c smsAuto = new SMS_Automation__c(
            SMS_Template__c = RI_TestUtility.getFakeId(Schema.SMS_Template__c.SObjectType), // Non-existent ID
            Recipient_Type__c = 'Contact Mobile'
        );

        Map<String, Object> bulkData = new Map<String, Object>();
        bulkData.put('smsTemplateMap', new Map<Id, SMS_Template__c>());

        // Test
        Test.startTest();
        String resolvedMessage = RI_SMSMessageResolver.getResolvedSMSMessage(testAccount, smsAuto, bulkData);
        Test.stopTest();

        // Verify
        Assert.isNull(resolvedMessage, 'Should return null for missing template');
    }

    /**
     * @description Tests with blank template body
     */
    @isTest
    static void testGetResolvedSMSMessageBlankBody() {
        // Create test data
        Account testAccount = new Account(Name = 'Test Account');
        insert testAccount;

        SMS_Template__c template = new SMS_Template__c(
            Name = 'Test SMS Template',
            Body__c = '' // Blank body
        );
        insert template;

        SMS_Automation__c smsAuto = new SMS_Automation__c(
            SMS_Template__c = template.Id,
            Recipient_Type__c = 'Contact Mobile'
        );

        Map<Id, SMS_Template__c> smsTemplateMap = new Map<Id, SMS_Template__c>();
        smsTemplateMap.put(template.Id, template);

        Map<String, Object> bulkData = new Map<String, Object>();
        bulkData.put('smsTemplateMap', smsTemplateMap);

        // Test
        Test.startTest();
        String resolvedMessage = RI_SMSMessageResolver.getResolvedSMSMessage(testAccount, smsAuto, bulkData);
        Test.stopTest();

        // Verify
        Assert.isNull(resolvedMessage, 'Should return null for blank template body');
    }

    /**
     * @description Tests prepareRecipientRecordsForMerger with Contact in recipientRecordsMap
     */
    @isTest
    static void testPrepareRecipientRecordsWithContact() {
        // Create test data
        Account testAccount = new Account(Name = 'Test Account');
        insert testAccount;

        Contact testContact = new Contact(
            FirstName = 'John',
            LastName = 'Doe',
            AccountId = testAccount.Id,
            Email = 'john@test.com'
        );
        insert testContact;

        VRNA__Policy__c testPolicy = new VRNA__Policy__c(
            Name = 'Test Policy',
            VRNA__Account__c = testAccount.Id,
            VRNA__Policy_Number__c = 'POL-12345'
        );
        insert testPolicy;

        SMS_Template__c template = new SMS_Template__c(
            Name = 'Test SMS Template',
            Body__c = 'Hello {!Contact.FirstName} {!Contact.LastName}, Policy: {!VRNA__Policy__c.VRNA__Policy_Number__c}'
        );
        insert template;

        SMS_Automation__c smsAuto = new SMS_Automation__c(
            SMS_Template__c = template.Id,
            Recipient_Type__c = 'Contact Mobile'
        );

        // Prepare bulk data with recipientRecordsMap containing Contact
        Map<Id, SMS_Template__c> smsTemplateMap = new Map<Id, SMS_Template__c>();
        smsTemplateMap.put(template.Id, template);

        Map<String, Object> recipientRecordsMap = new Map<String, Object>();
        recipientRecordsMap.put('Contact', testContact);

        Map<String, Object> bulkData = new Map<String, Object>();
        bulkData.put('smsTemplateMap', smsTemplateMap);
        bulkData.put('recipientRecordsMap', recipientRecordsMap);

        // Test
        Test.startTest();
        String resolvedMessage = RI_SMSMessageResolver.getResolvedSMSMessage(testPolicy, smsAuto, bulkData);
        Test.stopTest();

        // Verify Contact merge fields were resolved
        Assert.isNotNull(resolvedMessage, 'Should return resolved message');
        Assert.isTrue(resolvedMessage.contains('John'), 'Should contain contact first name');
        Assert.isTrue(resolvedMessage.contains('Doe'), 'Should contain contact last name');
        Assert.isTrue(resolvedMessage.contains('POL-12345'), 'Should contain policy number');
    }

    /**
     * @description Tests prepareRecipientRecordsForMerger with User in recipientRecordsMap
     */
    @isTest
    static void testPrepareRecipientRecordsWithUser() {
        // Create test data
        Account testAccount = new Account(Name = 'Test Account');
        insert testAccount;

        Profile producerProfile = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        User producerUser = new User(
            ProfileId = producerProfile.Id,
            FirstName = 'Producer',
            LastName = 'User',
            Email = 'producer@test.com',
            Username = 'producer.sms@test.com' + System.currentTimeMillis(),
            CompanyName = 'Test Company',
            Title = 'Producer',
            Alias = 'prod',
            TimeZoneSidKey = 'America/Los_Angeles',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            VRNA__Producer__c = true
        );
        insert producerUser;

        VRNA__Policy__c testPolicy = new VRNA__Policy__c(
            Name = 'Test Policy',
            VRNA__Account__c = testAccount.Id,
            VRNA__Policy_Number__c = 'POL-12345',
            VRNA__Primary_Producer__c = producerUser.Id
        );
        insert testPolicy;

        SMS_Template__c template = new SMS_Template__c(
            Name = 'Test SMS Template',
            Body__c = 'Hello {!User.FirstName} {!User.LastName}, Policy: {!VRNA__Policy__c.VRNA__Policy_Number__c}'
        );
        insert template;

        SMS_Automation__c smsAuto = new SMS_Automation__c(
            SMS_Template__c = template.Id,
            Recipient_Type__c = 'Primary Producer'
        );

        // Prepare bulk data with recipientRecordsMap containing User
        Map<Id, SMS_Template__c> smsTemplateMap = new Map<Id, SMS_Template__c>();
        smsTemplateMap.put(template.Id, template);

        Map<String, Object> recipientRecordsMap = new Map<String, Object>();
        recipientRecordsMap.put('User', producerUser);

        Map<String, Object> bulkData = new Map<String, Object>();
        bulkData.put('smsTemplateMap', smsTemplateMap);
        bulkData.put('recipientRecordsMap', recipientRecordsMap);

        // Test
        Test.startTest();
        String resolvedMessage = RI_SMSMessageResolver.getResolvedSMSMessage(testPolicy, smsAuto, bulkData);
        Test.stopTest();

        // Verify User merge fields were resolved
        Assert.isNotNull(resolvedMessage, 'Should return resolved message');
        Assert.isTrue(resolvedMessage.contains('Producer'), 'Should contain user first name');
        Assert.isTrue(resolvedMessage.contains('User'), 'Should contain user last name');
        Assert.isTrue(resolvedMessage.contains('POL-12345'), 'Should contain policy number');
    }

    /**
     * @description Tests prepareRecipientRecordsForMerger with Account in accountMap
     */
    @isTest
    static void testPrepareRecipientRecordsWithAccountMap() {
        // Create test data
        Account testAccount = new Account(Name = 'Test Account', Type = 'Customer', Phone = '555-1234');
        insert testAccount;

        VRNA__Policy__c testPolicy = new VRNA__Policy__c(
            Name = 'Test Policy',
            VRNA__Account__c = testAccount.Id,
            VRNA__Policy_Number__c = 'POL-12345'
        );
        insert testPolicy;

        SMS_Template__c template = new SMS_Template__c(
            Name = 'Test SMS Template',
            Body__c = 'Account: {!Account.Name}, Type: {!Account.Type}, Policy: {!VRNA__Policy__c.VRNA__Policy_Number__c}'
        );
        insert template;

        SMS_Automation__c smsAuto = new SMS_Automation__c(
            SMS_Template__c = template.Id,
            Recipient_Type__c = 'Contact Mobile'
        );

        // Prepare bulk data with accountMap
        Map<Id, SMS_Template__c> smsTemplateMap = new Map<Id, SMS_Template__c>();
        smsTemplateMap.put(template.Id, template);

        Map<Id, Account> accountMap = new Map<Id, Account>();
        accountMap.put(testAccount.Id, testAccount);

        Map<String, Object> bulkData = new Map<String, Object>();
        bulkData.put('smsTemplateMap', smsTemplateMap);
        bulkData.put('accountMap', accountMap);

        // Test
        Test.startTest();
        String resolvedMessage = RI_SMSMessageResolver.getResolvedSMSMessage(testPolicy, smsAuto, bulkData);
        Test.stopTest();

        // Verify Account merge fields were resolved from accountMap
        Assert.isNotNull(resolvedMessage, 'Should return resolved message');
        Assert.isTrue(resolvedMessage.contains('Test Account'), 'Should contain account name');
        Assert.isTrue(resolvedMessage.contains('Customer'), 'Should contain account type');
        Assert.isTrue(resolvedMessage.contains('POL-12345'), 'Should contain policy number');
    }

    /**
     * @description Tests prepareRecipientRecordsForMerger with all data sources
     */
    @isTest
    static void testPrepareRecipientRecordsWithAllData() {
        // Create test data
        Account testAccount = new Account(Name = 'Test Account', Type = 'Customer');
        insert testAccount;

        Contact testContact = new Contact(
            FirstName = 'Jane',
            LastName = 'Smith',
            AccountId = testAccount.Id,
            Email = 'jane@test.com'
        );
        insert testContact;

        Profile producerProfile = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        User producerUser = new User(
            ProfileId = producerProfile.Id,
            FirstName = 'Agent',
            LastName = 'Producer',
            Email = 'agent@test.com',
            Username = 'agent.sms@test.com' + System.currentTimeMillis(),
            CompanyName = 'Test Company',
            Title = 'Producer',
            Alias = 'agnt',
            TimeZoneSidKey = 'America/Los_Angeles',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US'
        );
        insert producerUser;

        VRNA__Policy__c testPolicy = new VRNA__Policy__c(
            Name = 'Test Policy',
            VRNA__Account__c = testAccount.Id,
            VRNA__Policy_Number__c = 'POL-99999'
        );
        insert testPolicy;

        SMS_Template__c template = new SMS_Template__c(
            Name = 'Test SMS Template',
            Body__c = 'Contact: {!Contact.FirstName}, Agent: {!User.FirstName}, Account: {!Account.Name}, Policy: {!VRNA__Policy__c.VRNA__Policy_Number__c}'
        );
        insert template;

        SMS_Automation__c smsAuto = new SMS_Automation__c(
            SMS_Template__c = template.Id,
            Recipient_Type__c = 'Contact Mobile'
        );

        // Prepare bulk data with ALL data sources
        Map<Id, SMS_Template__c> smsTemplateMap = new Map<Id, SMS_Template__c>();
        smsTemplateMap.put(template.Id, template);

        Map<Id, Account> accountMap = new Map<Id, Account>();
        accountMap.put(testAccount.Id, testAccount);

        Map<String, Object> recipientRecordsMap = new Map<String, Object>();
        recipientRecordsMap.put('Contact', testContact);
        recipientRecordsMap.put('User', producerUser);

        Map<String, Object> bulkData = new Map<String, Object>();
        bulkData.put('smsTemplateMap', smsTemplateMap);
        bulkData.put('accountMap', accountMap);
        bulkData.put('recipientRecordsMap', recipientRecordsMap);

        // Test
        Test.startTest();
        String resolvedMessage = RI_SMSMessageResolver.getResolvedSMSMessage(testPolicy, smsAuto, bulkData);
        Test.stopTest();

        // Verify ALL merge fields were resolved
        Assert.isNotNull(resolvedMessage, 'Should return resolved message');
        Assert.isTrue(resolvedMessage.contains('Jane'), 'Should contain contact first name from recipientRecordsMap');
        Assert.isTrue(resolvedMessage.contains('Agent'), 'Should contain user first name from recipientRecordsMap');
        Assert.isTrue(resolvedMessage.contains('Test Account'), 'Should contain account name from accountMap');
        Assert.isTrue(resolvedMessage.contains('POL-99999'), 'Should contain policy number');
    }

    /**
     * @description Tests prepareRecipientRecordsForMerger without accountMap
     */
    @isTest
    static void testPrepareRecipientRecordsWithoutAccountMap() {
        // Create test data
        Account testAccount = new Account(Name = 'Test Account');
        insert testAccount;

        Contact testContact = new Contact(
            FirstName = 'Test',
            LastName = 'Contact',
            AccountId = testAccount.Id,
            Email = 'test@test.com'
        );
        insert testContact;

        VRNA__Policy__c testPolicy = new VRNA__Policy__c(
            Name = 'Test Policy',
            VRNA__Account__c = testAccount.Id,
            VRNA__Policy_Number__c = 'POL-11111'
        );
        insert testPolicy;

        SMS_Template__c template = new SMS_Template__c(
            Name = 'Test SMS Template',
            Body__c = 'Hello {!Contact.FirstName}, Policy: {!VRNA__Policy__c.VRNA__Policy_Number__c}'
        );
        insert template;

        SMS_Automation__c smsAuto = new SMS_Automation__c(
            SMS_Template__c = template.Id,
            Recipient_Type__c = 'Contact Mobile'
        );

        // Prepare bulk data WITHOUT accountMap but WITH recipientRecordsMap
        Map<Id, SMS_Template__c> smsTemplateMap = new Map<Id, SMS_Template__c>();
        smsTemplateMap.put(template.Id, template);

        Map<String, Object> recipientRecordsMap = new Map<String, Object>();
        recipientRecordsMap.put('Contact', testContact);

        Map<String, Object> bulkData = new Map<String, Object>();
        bulkData.put('smsTemplateMap', smsTemplateMap);
        bulkData.put('recipientRecordsMap', recipientRecordsMap);
        // No accountMap added

        // Test
        Test.startTest();
        String resolvedMessage = RI_SMSMessageResolver.getResolvedSMSMessage(testPolicy, smsAuto, bulkData);
        Test.stopTest();

        // Verify Contact merge fields were resolved (tests recipientRecordsMap path)
        Assert.isNotNull(resolvedMessage, 'Should return resolved message');
        Assert.isTrue(resolvedMessage.contains('Test'), 'Should contain contact first name');
        Assert.isTrue(resolvedMessage.contains('POL-11111'), 'Should contain policy number');
    }

    /**
     * @description Tests prepareRecipientRecordsForMerger with null accountId
     */
    @isTest
    static void testPrepareRecipientRecordsWithNullAccountId() {
        // Create test data
        Account testAccount = new Account(Name = 'Test Account');
        insert testAccount;

        VRNA__Policy__c testPolicy = new VRNA__Policy__c(
            Name = 'Test Policy',
            VRNA__Account__c = null, // No account ID
            VRNA__Policy_Number__c = 'POL-00000'
        );
        insert testPolicy;

        SMS_Template__c template = new SMS_Template__c(
            Name = 'Test SMS Template',
            Body__c = 'Policy: {!VRNA__Policy__c.VRNA__Policy_Number__c}'
        );
        insert template;

        SMS_Automation__c smsAuto = new SMS_Automation__c(
            SMS_Template__c = template.Id,
            Recipient_Type__c = 'Contact Mobile'
        );

        // Prepare bulk data with accountMap but policy has null account
        Map<Id, SMS_Template__c> smsTemplateMap = new Map<Id, SMS_Template__c>();
        smsTemplateMap.put(template.Id, template);

        Map<Id, Account> accountMap = new Map<Id, Account>();
        accountMap.put(testAccount.Id, testAccount);

        Map<String, Object> bulkData = new Map<String, Object>();
        bulkData.put('smsTemplateMap', smsTemplateMap);
        bulkData.put('accountMap', accountMap);

        // Test
        Test.startTest();
        String resolvedMessage = RI_SMSMessageResolver.getResolvedSMSMessage(testPolicy, smsAuto, bulkData);
        Test.stopTest();

        // Verify message is still resolved without account
        Assert.isNotNull(resolvedMessage, 'Should return resolved message');
        Assert.isTrue(resolvedMessage.contains('POL-00000'), 'Should contain policy number');
    }

    /**
     * @description Tests prepareRecipientRecordsForMerger with null recipientRecordsMap
     */
    @isTest
    static void testPrepareRecipientRecordsWithNullRecipientMap() {
        // Create test data
        Account testAccount = new Account(Name = 'Test Account');
        insert testAccount;

        VRNA__Policy__c testPolicy = new VRNA__Policy__c(
            Name = 'Test Policy',
            VRNA__Account__c = testAccount.Id,
            VRNA__Policy_Number__c = 'POL-22222'
        );
        insert testPolicy;

        SMS_Template__c template = new SMS_Template__c(
            Name = 'Test SMS Template',
            Body__c = 'Account: {!Account.Name}, Policy: {!VRNA__Policy__c.VRNA__Policy_Number__c}'
        );
        insert template;

        SMS_Automation__c smsAuto = new SMS_Automation__c(
            SMS_Template__c = template.Id,
            Recipient_Type__c = 'Contact Mobile'
        );

        // Prepare bulk data with accountMap but WITHOUT recipientRecordsMap
        Map<Id, SMS_Template__c> smsTemplateMap = new Map<Id, SMS_Template__c>();
        smsTemplateMap.put(template.Id, template);

        Map<Id, Account> accountMap = new Map<Id, Account>();
        accountMap.put(testAccount.Id, testAccount);

        Map<String, Object> bulkData = new Map<String, Object>();
        bulkData.put('smsTemplateMap', smsTemplateMap);
        bulkData.put('accountMap', accountMap);
        // No recipientRecordsMap added

        // Test
        Test.startTest();
        String resolvedMessage = RI_SMSMessageResolver.getResolvedSMSMessage(testPolicy, smsAuto, bulkData);
        Test.stopTest();

        // Verify Account merge fields were resolved (tests accountMap path only)
        Assert.isNotNull(resolvedMessage, 'Should return resolved message');
        Assert.isTrue(resolvedMessage.contains('Test Account'), 'Should contain account name from accountMap');
        Assert.isTrue(resolvedMessage.contains('POL-22222'), 'Should contain policy number');
    }
}
