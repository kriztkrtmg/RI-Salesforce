/**
 * @description Test class for RI_SMSEventCreator
 * @author Binod Mishra
 * @date 2025
 */
@isTest
private class RI_SMSEventCreator_TEST {
    /**
     * @description Tests creating Event records for SMS messages
     */
    @isTest
    static void testCreateSMSEventRecords() {
        // Create test data
        Account testAccount = RI_TestUtility.createAccount('Test Account');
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

        // Test event creation
        Test.startTest();
        RI_SMSEventCreator.createSMSEventRecords(wrappers);
        Test.stopTest();

        // Verify results
        List<Event> events = [
            SELECT Id, WhatId, Subject, Type, Description
            FROM Event
            WHERE WhatId = :testAccount.Id
        ];

        Assert.areEqual(1, events.size(), 'Should create one Event');
        Assert.areEqual(testAccount.Id, events[0].WhatId, 'Event should be linked to account');
        Assert.areEqual('SMS', events[0].Type, 'Event type should be SMS');
    }

    /**
     * @description Tests creating Event records for multiple SMS messages
     */
    @isTest
    static void testCreateSMSEventRecordsMultiple() {
        // Create test data
        Account testAccount1 = RI_TestUtility.createAccount('Test Account 1');
        Account testAccount2 = RI_TestUtility.createAccount('Test Account 2');
        insert new List<Account>{ testAccount1, testAccount2 };

        // Create SMS detail wrappers
        List<RI_CommAutomationSMSHelper.SMSDetailWrapper> wrappers = new List<RI_CommAutomationSMSHelper.SMSDetailWrapper>();

        TwilioSF.TwilioSendSMS.SmsDetail smsDetail1 = new TwilioSF.TwilioSendSMS.SmsDetail(
            '1234567890',
            'Test SMS message 1',
            testAccount1.Id
        );

        TwilioSF.TwilioSendSMS.SmsDetail smsDetail2 = new TwilioSF.TwilioSendSMS.SmsDetail(
            '0987654321',
            'Test SMS message 2',
            testAccount2.Id
        );

        wrappers.add(new RI_CommAutomationSMSHelper.SMSDetailWrapper(smsDetail1, testAccount1.Id));
        wrappers.add(new RI_CommAutomationSMSHelper.SMSDetailWrapper(smsDetail2, testAccount2.Id));

        // Test event creation
        Test.startTest();
        RI_SMSEventCreator.createSMSEventRecords(wrappers);
        Test.stopTest();

        // Verify results
        List<Event> events = [
            SELECT Id, WhatId, Subject, Type
            FROM Event
            WHERE WhatId IN (:testAccount1.Id, :testAccount2.Id)
        ];

        Assert.areEqual(2, events.size(), 'Should create two Events');
    }

    /**
     * @description Tests with null wrapper list
     */
    @isTest
    static void testCreateSMSEventRecordsNullList() {
        // Test with null list
        Test.startTest();
        RI_SMSEventCreator.createSMSEventRecords(null);
        Test.stopTest();

        // Verify no events were created
        List<Event> events = [SELECT Id FROM Event];
        Assert.areEqual(0, events.size(), 'Should not create any Events');
    }

    /**
     * @description Tests with empty wrapper list
     */
    @isTest
    static void testCreateSMSEventRecordsEmptyList() {
        // Test with empty list
        Test.startTest();
        RI_SMSEventCreator.createSMSEventRecords(new List<RI_CommAutomationSMSHelper.SMSDetailWrapper>());
        Test.stopTest();

        // Verify no events were created
        List<Event> events = [SELECT Id FROM Event];
        Assert.areEqual(0, events.size(), 'Should not create any Events');
    }
}
