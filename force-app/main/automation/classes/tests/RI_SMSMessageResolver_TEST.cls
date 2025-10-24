/**
 * @description Test class for RI_SMSMessageResolver
 * @author Renegade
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
}
