/**
 * @description Test class for RI_CommAutomationSMSHelper
 * @author Renegade
 */
@isTest
private class RI_CommAutomationSMSHelper_TEST {
    /**
     * @description Tests backward compatibility method sendBulkSMSMessages with SmsDetail list
     */
    @isTest
    static void testSendBulkSMSMessagesBackwardCompatibility() {
        // Create test data
        Account testAccount = new Account(Name = 'Test Account');
        insert testAccount;

        // Create SMS details using constructor
        List<TwilioSF.TwilioSendSMS.SmsDetail> smsDetails = new List<TwilioSF.TwilioSendSMS.SmsDetail>();

        TwilioSF.TwilioSendSMS.SmsDetail smsDetail1 = new TwilioSF.TwilioSendSMS.SmsDetail(
            '1234567890',
            'Test SMS message 1',
            testAccount.Id
        );
        smsDetails.add(smsDetail1);

        TwilioSF.TwilioSendSMS.SmsDetail smsDetail2 = new TwilioSF.TwilioSendSMS.SmsDetail(
            '0987654321',
            'Test SMS message 2',
            testAccount.Id
        );
        smsDetails.add(smsDetail2);

        // Test backward compatibility method
        Test.startTest();
        Integer result = RI_CommAutomationSMSHelper.sendBulkSMSMessages(smsDetails);
        Test.stopTest();

        // Verify results
        Assert.areEqual(2, result, 'Should return count of messages sent');
    }

    /**
     * @description Tests sendBulkSMSMessages with wrapper list
     */
    @isTest
    static void testSendBulkSMSMessagesWithWrappers() {
        // Create test data
        Account testAccount = new Account(Name = 'Test Account');
        insert testAccount;

        // Create SMS detail wrappers
        List<RI_CommAutomationSMSHelper.SMSDetailWrapper> wrappers = new List<RI_CommAutomationSMSHelper.SMSDetailWrapper>();

        TwilioSF.TwilioSendSMS.SmsDetail smsDetail = new TwilioSF.TwilioSendSMS.SmsDetail(
            '1234567890',
            'Test SMS message',
            testAccount.Id
        );

        RI_CommAutomationSMSHelper.SMSDetailWrapper wrapper = new RI_CommAutomationSMSHelper.SMSDetailWrapper(
            smsDetail,
            testAccount.Id
        );
        wrappers.add(wrapper);

        // Test wrapper method
        Test.startTest();
        Integer result = RI_CommAutomationSMSHelper.sendBulkSMSMessages(wrappers);
        Test.stopTest();

        // Verify results
        Assert.areEqual(1, result, 'Should return count of messages sent');

        // Verify Event records were created
        List<Event> events = [SELECT Id, WhatId, Type FROM Event WHERE WhatId = :testAccount.Id];
        Assert.areEqual(1, events.size(), 'Should create one Event');
        Assert.areEqual('SMS', events[0].Type, 'Event type should be SMS');
    }

    /**
     * @description Tests sendBulkSMSMessages with empty list
     */
    @isTest
    static void testSendBulkSMSMessagesEmptyList() {
        List<TwilioSF.TwilioSendSMS.SmsDetail> smsDetails = new List<TwilioSF.TwilioSendSMS.SmsDetail>();

        Test.startTest();
        Integer result = RI_CommAutomationSMSHelper.sendBulkSMSMessages(smsDetails);
        Test.stopTest();

        Assert.areEqual(0, result, 'Should return 0 for empty list');
    }

    /**
     * @description Tests sendBulkSMSMessages with null list
     */
    @isTest
    static void testSendBulkSMSMessagesNullList() {
        List<RI_CommAutomationSMSHelper.SMSDetailWrapper> wrappers = null;

        Test.startTest();
        Integer result = RI_CommAutomationSMSHelper.sendBulkSMSMessages(wrappers);
        Test.stopTest();

        Assert.areEqual(0, result, 'Should return 0 for null list');
    }

    /**
     * @description Tests prepareSMSMessagesForRecord
     */
    @isTest
    static void testPrepareSMSMessagesForRecord() {
        // Create test data
        Account testAccount = new Account(Name = 'Test Account');
        insert testAccount;

        Contact testContact = new Contact(
            FirstName = 'Test',
            LastName = 'Contact',
            AccountId = testAccount.Id,
            Phone = '1234567890',
            Email = 'test@example.com'
        );
        insert testContact;

        SMS_Template__c template = new SMS_Template__c(Name = 'Test SMS Template', Body__c = 'Hello {!Account.Name}');
        insert template;

        Communication_Automation__c automation = new Communication_Automation__c(
            Name = 'Test Automation',
            Target_Object__c = 'Account',
            Is_Active__c = true,
            Lifecycle_Stage__c = 'Onboarding',
            Execution_Time__c = Datetime.newInstance(2025, 1, 1, 9, 0, 0),
            Schedule_Frequency__c = 'Daily'
        );
        insert automation;

        SMS_Automation__c smsAuto = new SMS_Automation__c(
            Communication_Automation__c = automation.Id,
            SMS_Template__c = template.Id,
            Recipient_Type__c = 'Contact Phone'
        );
        insert smsAuto;

        // Query automation with related records
        automation = [
            SELECT Id, Name, Target_Object__c, (SELECT Id, SMS_Template__c, Recipient_Type__c FROM SMS_Automations__r)
            FROM Communication_Automation__c
            WHERE Id = :automation.Id
        ];

        // Prepare bulk data
        Map<Id, List<Contact>> accountContactsMap = new Map<Id, List<Contact>>();
        accountContactsMap.put(testAccount.Id, new List<Contact>{ testContact });

        Map<Id, SMS_Template__c> smsTemplateMap = new Map<Id, SMS_Template__c>();
        smsTemplateMap.put(template.Id, template);

        Map<Id, Account> accountMap = new Map<Id, Account>();
        accountMap.put(testAccount.Id, testAccount);

        Map<String, Object> bulkData = new Map<String, Object>();
        bulkData.put('accountContactsMap', accountContactsMap);
        bulkData.put('smsTemplateMap', smsTemplateMap);
        bulkData.put('accountMap', accountMap);

        // Test
        Test.startTest();
        List<TwilioSF.TwilioSendSMS.SmsDetail> result = RI_CommAutomationSMSHelper.prepareSMSMessagesForRecord(
            testAccount,
            automation,
            bulkData
        );
        Test.stopTest();

        // Verify
        Assert.areEqual(1, result.size(), 'Should return one SMS detail');
    }

    /**
     * @description Tests prepareSMSMessagesForRecord with no SMS automations
     */
    @isTest
    static void testPrepareSMSMessagesForRecordNoAutomations() {
        Account testAccount = new Account(Name = 'Test Account');
        insert testAccount;

        Communication_Automation__c automation = new Communication_Automation__c(
            Name = 'Test Automation',
            Target_Object__c = 'Account',
            Is_Active__c = true,
            Lifecycle_Stage__c = 'Onboarding',
            Execution_Time__c = Datetime.newInstance(2025, 1, 1, 9, 0, 0),
            Schedule_Frequency__c = 'Daily'
        );
        insert automation;

        // Query automation with no SMS automations
        automation = [
            SELECT Id, Name, Target_Object__c, (SELECT Id FROM SMS_Automations__r)
            FROM Communication_Automation__c
            WHERE Id = :automation.Id
        ];

        Map<String, Object> bulkData = new Map<String, Object>();

        Test.startTest();
        List<TwilioSF.TwilioSendSMS.SmsDetail> result = RI_CommAutomationSMSHelper.prepareSMSMessagesForRecord(
            testAccount,
            automation,
            bulkData
        );
        Test.stopTest();

        Assert.areEqual(0, result.size(), 'Should return empty list when no SMS automations');
    }

    /**
     * @description Tests SMSDetailWrapper constructor
     */
    @isTest
    static void testSMSDetailWrapperConstructor() {
        Account testAccount = new Account(Name = 'Test Account');
        insert testAccount;

        TwilioSF.TwilioSendSMS.SmsDetail smsDetail = new TwilioSF.TwilioSendSMS.SmsDetail(
            '1234567890',
            'Test message',
            testAccount.Id
        );

        Test.startTest();
        RI_CommAutomationSMSHelper.SMSDetailWrapper wrapper = new RI_CommAutomationSMSHelper.SMSDetailWrapper(
            smsDetail,
            testAccount.Id
        );
        Test.stopTest();

        Assert.isNotNull(wrapper.smsDetail, 'SMS detail should be set');
        Assert.areEqual(testAccount.Id, wrapper.targetRecordId, 'Target record ID should match');
    }
}
