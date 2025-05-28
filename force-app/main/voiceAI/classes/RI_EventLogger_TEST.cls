@SuppressWarnings('PMD.ExcessiveParameterList')
@IsTest
private class RI_EventLogger_TEST {
    @TestSetup
    static void setupTestData() {
        AcctSeed__Billing_Format__c billingFormat = RI_TestUtility.createBillingFormat();
        insert billingFormat;

        AcctSeed__GL_Account__c bank = RI_TestUtility.createBankAccount();
        insert bank;

        AcctSeed__Ledger__c ledger = RI_TestUtility.createLedger(billingFormat.Id, bank.Id);
        ledger.Name = 'Renegade Insurance';
        insert ledger;

        Account billingCompany = RI_TestUtility.createCarrierAccount('TestCarrier');
        billingCompany.Payment_Link__c = 'https://payment.example.com';
        insert billingCompany;

        Account testAccount = RI_TestUtility.createAccount('Test Account');
        testAccount.VRNA__Email__c = 'some.test.account@example.com';
        testAccount.Phone = '9596979899';
        testAccount.Agency__c = 'Renegade Insurance';
        testAccount.Branch__c = 'HIG Insurance';
        insert testAccount;

        VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Pending Cancellation', false);
        testPolicy.VRNA__Policy_Number__c = 'POL-123';
        testPolicy.VRNA__Issuing_Carrier__c = billingCompany.Id;
        testPolicy.VRNA__Policy_Type__c = 'Homeowners';
        testPolicy.Payment_Type__c = 'Mortgagee Pay';
        testPolicy.Pay_Mode__c = 'Manual';
        testPolicy.VRNA__Billing_Company__c = billingCompany.Id;
        testPolicy.VRNA__Branch__c = 'HIG Insurance';
        testPolicy.VRNA__Cancellation_Date__c = Date.today().addDays(30);
        testPolicy.VRNA__Cancellation_Reason__c = 'Other';
        insert testPolicy;

        EmailMessage testEmail = new EmailMessage(RelatedToId = testPolicy.Id);
        insert testEmail;
    }

    /**
     * @description Test method to verify successful webhook result logging
     */
    @IsTest
    static void testLogWebhookResultSuccess() {
        // Given
        VRNA__Policy__c testPolicy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];
        System.debug('testPolicy: ' + testPolicy.Id);
        EmailMessage testEmail = [SELECT Id, RelatedToId FROM EmailMessage WHERE RelatedToId = :testPolicy.Id];
        System.debug('testEmail: ' + testEmail.Id);

        RI_VoiceAIResponseWrapper response = new RI_VoiceAIResponseWrapper();
        response.success = true;
        response.message = 'Test success message';
        response.callSid = 'CA123456789';
        response.conversation_id = 'conv-001';

        // When
        Test.startTest();
        RI_EventLogger.logWebhookResult(testEmail, response);
        Test.stopTest();

        // Then
        List<Event> events = [
            SELECT
                Id,
                WhatId,
                Subject,
                Description,
                Call_Success__c,
                Call_SID__c,
                Conversation_ID__c,
                Triggered_By_Email__c
            FROM Event
            WHERE WhatId = :testPolicy.Id
        ];

        System.debug('events: ' + events);

        System.assertEquals(1, events.size(), 'Should have created one event');
        Event createdEvent = events[0];
        System.assertEquals(testPolicy.Id, createdEvent.WhatId, 'WhatId should match');
        System.assertEquals('Voice AI Webhook Call', createdEvent.Subject, 'Subject should match');
        System.assertEquals(
            'Webhook response: ' + response.message,
            createdEvent.Description,
            'Description should match'
        );
        System.assertEquals(true, createdEvent.Call_Success__c, 'Call success should match');
        System.assertEquals(response.callSid, createdEvent.Call_SID__c, 'Call SID should match');
        System.assertEquals(response.conversation_id, createdEvent.Conversation_ID__c, 'Conversation ID should match');
        System.assertEquals(
            System.URL.getOrgDomainUrl().toExternalForm() + '/' + testEmail.Id,
            createdEvent.Triggered_By_Email__c,
            'Triggered by email should match'
        );
    }

    /**
     * @description Test method to verify behavior when response is null
     */
    @IsTest
    static void testLogWebhookResultNullResponse() {
        // Given
        VRNA__Policy__c testPolicy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];
        System.debug('testPolicy: ' + testPolicy.Id);
        EmailMessage testEmail = [SELECT Id, RelatedToId FROM EmailMessage WHERE RelatedToId = :testPolicy.Id];
        System.debug('testEmail: ' + testEmail.Id);

        // When
        Test.startTest();
        RI_EventLogger.logWebhookResult(testEmail, null);
        Test.stopTest();

        // Then
        List<Event> events = [
            SELECT Id
            FROM Event
            WHERE WhatId = :testPolicy.Id
        ];

        System.debug('events: ' + events);

        System.assertEquals(0, events.size(), 'No event should be created for null response');
    }

    @IsTest
    static void testEventLoggerException() {
        RI_VoiceAIResponseWrapper response = new RI_VoiceAIResponseWrapper();
        response.success = true;
        response.message = 'Test success message';
        response.callSid = 'CA123456789';
        response.conversation_id = 'conv-001';

        Test.startTest();
        try {
            RI_EventLogger.logWebhookResult(null, response);
        } catch (RI_EventLogger.EventLoggerException e) {
            System.assert(
                e.getMessage().contains('Error logging webhook response'),
                'Expected error message in exception'
            );
        }
    }
}
