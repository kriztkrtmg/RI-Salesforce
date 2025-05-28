/**
 * @class RI_VoiceAICallQueueProcessor_TEST
 * @description Test class for RI_VoiceAICallQueueProcessor
 */
@IsTest
private class RI_VoiceAICallQueueProcessor_TEST {
    private class SuccessMock implements HttpCalloutMock {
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

    // Mock for failed webhook response
    private class ErrorMock implements HttpCalloutMock {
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

        // Create multiple test email messages
        List<EmailMessage> testEmails = new List<EmailMessage>();
        for (Integer i = 0; i < 3; i++) {
            testEmails.add(
                new EmailMessage(
                    RelatedToId = testPolicy.Id,
                    Subject = 'Test Email ' + i,
                    TextBody = 'Test Body ' + i,
                    Is_Webhook_Triggered__c = false,
                    MessageDate = System.today(),
                    Webhook_Error__c = null
                )
            );
        }
        insert testEmails;
    }

    @IsTest
    static void testSuccessfulBatchProcessing() {
        // Get test emails
        List<EmailMessage> testEmails = [
            SELECT Id, Subject, MessageDate, RelatedToId, Webhook_Error__c, Is_Webhook_Triggered__c
            FROM EmailMessage
        ];

        // Mock successful webhook responses
        Test.setMock(HttpCalloutMock.class, new SuccessMock());

        Test.startTest();
        System.enqueueJob(new RI_VoiceAICallQueueProcessor(testEmails));
        Test.stopTest();

        // Verify all emails were processed
        List<EmailMessage> processedEmails = [
            SELECT Id, Subject, MessageDate, RelatedToId, Is_Webhook_Triggered__c, Webhook_Error__c
            FROM EmailMessage
        ];
        System.debug('processedEmails: ' + processedEmails);
        for (EmailMessage email : processedEmails) {
            System.assertEquals(
                true,
                email.Is_Webhook_Triggered__c,
                'Email ' + email.Id + ' should be marked as processed'
            );
        }
    }

    @IsTest
    static void testWebhookFailureHandling() {
        // Get test emails
        List<EmailMessage> testEmails = [SELECT Id, Subject, MessageDate, RelatedToId FROM EmailMessage];

        // Mock failed webhook responses
        Test.setMock(HttpCalloutMock.class, new ErrorMock());

        Test.startTest();
        System.enqueueJob(new RI_VoiceAICallQueueProcessor(testEmails));
        Test.stopTest();

        // Verify emails were not marked as processed due to webhook failure
        List<EmailMessage> processedEmails = [
            SELECT Id, Subject, MessageDate, RelatedToId, Is_Webhook_Triggered__c, Webhook_Error__c
            FROM EmailMessage
        ];
        for (EmailMessage email : processedEmails) {
            System.assertEquals(
                false,
                email.Is_Webhook_Triggered__c,
                'Email ' + email.Id + ' should not be marked as processed after webhook failure'
            );
        }
    }

    @IsTest
    static void testEmptyEmailList() {
        Test.startTest();
        System.enqueueJob(new RI_VoiceAICallQueueProcessor(new List<EmailMessage>()));
        Test.stopTest();

        System.assert(true, 'No errors should occur with empty list');
        // No assertions needed as we're just verifying no errors occur with empty list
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
