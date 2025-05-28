/**
 * @class RI_VoiceAIWebhookServiceTest
 * @description Test class for RI_VoiceAIWebhookService
 */
@IsTest
private class RI_VoiceAIWebhookService_TEST {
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

        // Create test email message
        EmailMessage testEmail = new EmailMessage(
            RelatedToId = testPolicy.Id,
            Subject = 'Test Email',
            TextBody = 'Test Body',
            Is_Webhook_Triggered__c = false,
            MessageDate = System.today(),
            Webhook_Error__c = null
        );
        insert testEmail;

        // Create test task
        Task testTask = new Task(
            WhatId = testPolicy.Id,
            Subject = 'Test Task',
            RecordTypeId = Schema.SObjectType.Task.getRecordTypeInfosByDeveloperName()
                .get('Save_Cancellation')
                .getRecordTypeId()
        );
        insert testTask;

        // Create test task audit trail
        VRNA__Task_Audit_Trail__c testAuditTrail = new VRNA__Task_Audit_Trail__c(
            VRNA__Task_ID__c = testTask.Id,
            VRNA__Audit_Trail__c = 'Test Audit Trail'
        );
        insert testAuditTrail;
    }

    @IsTest
    static void testSuccessfulWebhookProcessing() {
        // Get test data
        EmailMessage testEmail = [
            SELECT Id, Subject, MessageDate, RelatedToId, Is_Webhook_Triggered__c, Webhook_Error__c
            FROM EmailMessage
            LIMIT 1
        ];

        // Mock the webhook response
        Test.setMock(HttpCalloutMock.class, new MockWebhookResponse(200, 'Success'));

        Test.startTest();
        RI_VoiceAIWebhookService.processCallWebhook(testEmail);
        Test.stopTest();

        // Verify results
        EmailMessage updatedEmail = [
            SELECT Id, Subject, MessageDate, RelatedToId, Is_Webhook_Triggered__c, Webhook_Error__c
            FROM EmailMessage
            WHERE Id = :testEmail.Id
        ];
        System.assertEquals(true, updatedEmail.Is_Webhook_Triggered__c, 'Email should be marked as processed');
        System.assertEquals(null, updatedEmail.Webhook_Error__c, 'No error should be recorded');
    }

    @IsTest
    static void testMissingPolicy() {
        // Create email without related policy
        EmailMessage testEmail = new EmailMessage(
            Subject = 'Test Email',
            TextBody = 'Test Body',
            MessageDate = System.today()
        );
        insert testEmail;

        Test.startTest();
        try {
            RI_VoiceAIWebhookService.processCallWebhook(testEmail);
            System.assert(false, 'Should have thrown an exception');
        } catch (RI_VoiceAIWebhookService.VoiceAIWebhookException e) {
            System.assert(
                e.getMessage().contains('No related Policy found'),
                'Exception message should indicate missing policy'
            );
        }
        Test.stopTest();
    }

    @IsTest
    static void testWebhookFailure() {
        // Get test data
        EmailMessage testEmail = [
            SELECT Id, Subject, MessageDate, RelatedToId, Is_Webhook_Triggered__c, Webhook_Error__c
            FROM EmailMessage
            LIMIT 1
        ];

        // Mock failed webhook response
        Test.setMock(HttpCalloutMock.class, new MockWebhookResponse(500, 'Server Error'));

        Test.startTest();
        RI_VoiceAIWebhookService.processCallWebhook(testEmail);
        Test.stopTest();

        // Verify email is marked as not processed and error is recorded
        EmailMessage updatedEmail = [
            SELECT Id, Is_Webhook_Triggered__c, Webhook_Error__c, MessageDate, RelatedToId
            FROM EmailMessage
            WHERE Id = :testEmail.Id
        ];
        System.assertEquals(
            false,
            updatedEmail.Is_Webhook_Triggered__c,
            'Email should not be marked as processed after failure'
        );
        System.assertNotEquals(null, updatedEmail.Webhook_Error__c, 'Error message should be recorded');
        System.assert(
            updatedEmail.Webhook_Error__c.contains('Server Error'),
            'Error message should contain server error details'
        );
    }

    /**
     * Mock class for webhook HTTP callouts
     */
    private class MockWebhookResponse implements HttpCalloutMock {
        private Integer statusCode;
        private String status;

        public MockWebhookResponse(Integer statusCode, String status) {
            this.statusCode = statusCode;
            this.status = status;
        }

        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(statusCode);
            res.setStatus(status);
            String jsonResponse =
                '{' +
                '"success": true,' +
                '"message": "Call accepted",' +
                '"conversation_id": "conv-001",' +
                '"callSid": "CA12345"' +
                '}';
            res.setBody(jsonResponse);
            return res;
        }
    }
}
