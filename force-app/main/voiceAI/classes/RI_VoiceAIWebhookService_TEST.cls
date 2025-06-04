/**
 * @class RI_VoiceAIWebhookServiceTest
 * @description Test class for RI_VoiceAIWebhookService
 */
@IsTest
private class RI_VoiceAIWebhookService_TEST {
    // Mock class to simulate a successful webhook callout
    private class SuccessMock implements HttpCalloutMock {
        /**
         * @method respond
         * @description Responds to the HTTP request with a successful webhook response.
         * @param req The HTTP request received by the mock.
         * @return HttpResponse The HTTP response with success status and message.
         */
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setBody(
                '{"success": true, "message": "Webhook call successful", "callSid": "CA999", "conversation_id": "conv-001"}'
            );
            res.setStatusCode(200);
            return res;
        }
    }

    // Mock class to simulate a failed webhook callout
    private class ErrorMock implements HttpCalloutMock {
        /**
         * @method respond
         * @description Responds to the HTTP request with a failed webhook response.
         * @param req The HTTP request received by the mock.
         * @return HttpResponse The HTTP response with failure status and message.
         */
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setBody('{"success": false, "message": "Failure"}');
            res.setStatusCode(500);
            res.setStatus('Internal Server Error');
            return res;
        }
    }

    @TestSetup
    static void setupTestData() {
        // Common reference data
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

        EmailMessage testEmail = new EmailMessage(
            RelatedToId = testPolicy.Id,
            Subject = 'Test Email',
            TextBody = 'Test Body',
            Is_Webhook_Triggered__c = false,
            MessageDate = System.today()
        );
        insert testEmail;

        Task testTask = new Task(
            WhatId = testPolicy.Id,
            Subject = 'Test Task',
            RecordTypeId = Schema.SObjectType.Task.getRecordTypeInfosByDeveloperName()
                .get('Save_Cancellation')
                .getRecordTypeId()
        );
        insert testTask;

        VRNA__Task_Audit_Trail__c testAuditTrail = new VRNA__Task_Audit_Trail__c(
            VRNA__Task_ID__c = testTask.Id,
            VRNA__Audit_Trail__c = 'Test Audit Trail'
        );
        insert testAuditTrail;
    }

    @IsTest
    static void testSuccessfulWebhookProcessing() {
        EmailMessage email = [
            SELECT Id, Subject, RelatedToId, Is_Webhook_Triggered__c, Webhook_Error__c, MessageDate
            FROM EmailMessage
            LIMIT 1
        ];

        Test.setMock(HttpCalloutMock.class, new SuccessMock());

        Test.startTest();
        RI_VoiceAIWebhookService.processCallWebhook(email);
        Test.stopTest();

        EmailMessage updated = [
            SELECT Is_Webhook_Triggered__c, Webhook_Error__c
            FROM EmailMessage
            WHERE Id = :email.Id
        ];
        System.assertEquals(true, updated.Is_Webhook_Triggered__c, 'Email should be marked as processed');
        System.assertEquals(null, updated.Webhook_Error__c, 'No webhook error should be recorded');
    }

    @IsTest
    static void testWebhookWithMissingPolicy() {
        EmailMessage email = new EmailMessage(
            Subject = 'Missing Policy Email',
            TextBody = 'No RelatedToId',
            MessageDate = System.today()
        );
        insert email;

        Test.startTest();
        try {
            RI_VoiceAIWebhookService.processCallWebhook(email);
            System.assert(false, 'Expected exception for missing related policy');
        } catch (RI_VoiceAIWebhookService.VoiceAIWebhookException e) {
            System.assert(e.getMessage().contains('No related Policy found'), 'Should throw for missing policy');
        }
        Test.stopTest();
    }

    @IsTest
    static void testWebhookCalloutFailure() {
        EmailMessage email = [
            SELECT Id, Subject, RelatedToId, Is_Webhook_Triggered__c, Webhook_Error__c, MessageDate
            FROM EmailMessage
            LIMIT 1
        ];

        Test.setMock(HttpCalloutMock.class, new ErrorMock());

        Test.startTest();
        RI_VoiceAIWebhookService.processCallWebhook(email);
        Test.stopTest();

        EmailMessage updated = [
            SELECT Is_Webhook_Triggered__c, Webhook_Error__c
            FROM EmailMessage
            WHERE Id = :email.Id
        ];
        System.assertEquals(false, updated.Is_Webhook_Triggered__c, 'Email should not be marked processed on error');
        System.assertNotEquals(null, updated.Webhook_Error__c, 'Webhook error message should be recorded');
        System.assert(updated.Webhook_Error__c.contains('Server Error'), 'Should record HTTP error details');
    }
}
