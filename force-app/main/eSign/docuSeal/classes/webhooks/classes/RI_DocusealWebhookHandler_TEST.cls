/**
 * @description       : Test for RI_DocusealWebhookHandler
 * @author            : Arijeet
 * @group             : eSign
 * @last modified on  : 12-01-2025
 * @last modified by  : Arijeet
 **/
@isTest
private class RI_DocusealWebhookHandler_TEST {
    static final Id LEAD_AGENT_SUSPECT = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName()
        .get('Agent_Account_Suspect_Prospect')
        .getRecordTypeId();

    /**
     * @description Test Setup Method
     * Prepares test data for various test scenarios
     */
    @testSetup
    static void setupTestData() {
        User adminUser = RI_TestUtility.createAdminUser();
        System.runAs(adminUser) {
            // Create test Account
            Account testAccount = new Account(
                Name = 'Test Account',
                Phone = '1234567890',
                VRNA__Email__c = 'test@test.com',
                RecordTypeId = LEAD_AGENT_SUSPECT
            );
            insert testAccount;

            RI_DocuSeal_Creds__c testCred = new RI_DocuSeal_Creds__c(
                webhook_key__c = 'testWebhookKey1',
                key__c = 'adminKey1',
                adminEmail__c = 'admin1@renegadeinsurance.com'
            );
            insert testCred;
        }
    }

    /**
     * @description Get the admin user
     * @return User The admin user
     */
    static User getAdminUser() {
        return [SELECT Id FROM User WHERE email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
    }

    /**
     * @description Test successful webhook processing for form viewed event
     */
    @isTest
    static void testHandleWebhookFormViewed() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            // Prepare test request
            RestRequest req = prepareRestRequest('form.viewed');
            RestResponse res = new RestResponse();

            Test.startTest();
            RestContext.request = req;
            RestContext.response = res;

            RI_DocusealWebhookHandler.handleWebhook();
            Test.stopTest();

            // Assertions
            System.assertEquals(200, res.statusCode, 'Response status code should be 200');
            List<Docuseal_Webhook_Entry__c> webhookEntries = [
                SELECT Id, Event_Type__c, Status__c
                FROM Docuseal_Webhook_Entry__c
            ];
            System.assertEquals(1, webhookEntries.size(), 'One webhook entry should be created');
            System.assertEquals('form.viewed', webhookEntries[0].Event_Type__c, 'Event type should match');
        }
    }

    /**
     * @description Test successful webhook processing for form declined event
     */
    @isTest
    static void testHandleWebhookFormDeclined() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            // Prepare test request
            RestRequest req = prepareRestRequest('form.declined');
            RestResponse res = new RestResponse();

            Test.startTest();
            RestContext.request = req;
            RestContext.response = res;

            RI_DocusealWebhookHandler.handleWebhook();
            Test.stopTest();

            // Assertions
            System.assertEquals(200, res.statusCode, 'Response status code should be 200');
            List<Docuseal_Webhook_Entry__c> webhookEntries = [
                SELECT Id, Event_Type__c, Status__c, Comments__c
                FROM Docuseal_Webhook_Entry__c
            ];
            System.assertEquals(1, webhookEntries.size(), 'One webhook entry should be created');
            System.assertEquals('form.declined', webhookEntries[0].Event_Type__c, 'Event type should match');
            System.assertNotEquals(null, webhookEntries[0].Comments__c, 'Decline reason should be captured');
        }
    }

    /**
     * @description Test successful webhook processing for form completed event
     */
    @isTest
    static void testHandleWebhookFormCompleted() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            // Prepare test request
            RestRequest req = prepareRestRequest('form.completed');
            RestResponse res = new RestResponse();

            Test.startTest();
            RestContext.request = req;
            RestContext.response = res;

            RI_DocusealWebhookHandler.handleWebhook();
            Test.stopTest();

            // Assertions
            System.assertEquals(200, res.statusCode, 'Response status code should be 200');
            List<Docuseal_Webhook_Entry__c> webhookEntries = [
                SELECT Id, Event_Type__c, Status__c, Document_Type__c, Document_URL__c
                FROM Docuseal_Webhook_Entry__c
            ];
            System.assertEquals(19, webhookEntries.size(), '19 webhook entries should be created');
            System.assertEquals('form.completed', webhookEntries[0].Event_Type__c, 'Event type should match');
            System.assertNotEquals(null, webhookEntries[0].Document_Type__c, 'Document type should be captured');
        }
    }

    /**
     * @description Test successful webhook processing for submission created event
     */
    @isTest
    static void testHandleWebhookSubmissionCreated() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            // Prepare test request
            RestRequest req = prepareRestRequest('submission.created');
            RestResponse res = new RestResponse();

            Test.startTest();
            RestContext.request = req;
            RestContext.response = res;

            RI_DocusealWebhookHandler.handleWebhook();
            Test.stopTest();

            // Assertions
            System.assertEquals(200, res.statusCode, 'Response status code should be 200');

            // submission.created event creates ESign_Submission__c records, not webhook entries
            List<ESign_Submission__c> submissions = [
                SELECT Id, Submission_ID__c, Recipient_Email__c, Document_Type__c, Template_Name__c, Status__c, Linked_Account__c
                FROM ESign_Submission__c
            ];
            System.assertEquals(1, submissions.size(), 'One ESign_Submission__c record should be created');
            System.assertEquals('test-submission-id', submissions[0].Submission_ID__c, 'Submission ID should match');
            System.assertEquals('test@test.com', submissions[0].Recipient_Email__c, 'Recipient email should match');
            System.assertEquals('FDD', submissions[0].Document_Type__c, 'Document type should match parsed value (template.name for API path)');
            System.assertEquals('FDD', submissions[0].Template_Name__c, 'Template name should preserve raw DocuSeal template name');
            System.assertEquals('Sent', submissions[0].Status__c, 'Status should match');

            // Verify webhook entries are created for submission.created (processed by trigger)
            List<Docuseal_Webhook_Entry__c> webhookEntries = [
                SELECT Id, Event_Type__c
                FROM Docuseal_Webhook_Entry__c
            ];
            System.assertEquals(1, webhookEntries.size(), 'One webhook entry should be created for submission.created event');
            System.assertEquals('submission.created', webhookEntries[0].Event_Type__c, 'Webhook entry should reflect submission.created');
        }
    }

    /**
     * @description Embed submissions arrive with a human-readable template name
     * ("{Recipient} - {DocType} - {MM/DD}") that must NOT land in Document_Type__c.
     * The doc type comes from the structured template.external_id
     * ("recordId~signerName~documentType"). Template_Name__c keeps the raw name.
     */
    @isTest
    static void testHandleWebhookSubmissionCreatedEmbedPath() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            Account testAccount = [SELECT Id FROM Account WHERE Name = 'Test Account' LIMIT 1];

            String rawTemplateName = 'Test Account - Signed Application - 12/22';
            String externalId = testAccount.Id + '~Test Signer~Signed Application';

            String payload =
                '{' +
                '"event_type":"submission.created",' +
                '"timestamp":"2025-12-22T12:00:00Z",' +
                '"data":{' +
                '"source":"embed",' +
                '"email":"signer@test.com",' +
                '"submission_id":"embed-submission-id",' +
                '"id":"embed-submission-id",' +
                '"status":"sent",' +
                '"template":{"external_id":"' + externalId + '","name":"' + rawTemplateName + '"},' +
                '"submitters":[{' +
                '"id":2592696,' +
                '"slug":"embedSlug",' +
                '"name":"Test Signer",' +
                '"email":"signer@test.com",' +
                '"phone":"+19998887776",' +
                '"submission_id":"embed-submission-id",' +
                '"external_id":"' + externalId + '",' +
                '"sent_at":"2025-12-22T12:00:00Z",' +
                '"created_at":"2025-12-22T12:00:00Z",' +
                '"status":"sent",' +
                '"role":"Recipient"' +
                '}]' +
                '}}';

            RestRequest req = new RestRequest();
            req.httpMethod = 'POST';
            req.headers.put('Auth-Key', 'test-secret-key');
            req.requestBody = Blob.valueOf(payload);
            RestResponse res = new RestResponse();

            Test.startTest();
            RestContext.request = req;
            RestContext.response = res;
            RI_DocusealWebhookHandler.handleWebhook();
            Test.stopTest();

            System.assertEquals(200, res.statusCode, 'Response status code should be 200');

            List<ESign_Submission__c> submissions = [
                SELECT Id, Submission_ID__c, Document_Type__c, Template_Name__c, Linked_Account__c
                FROM ESign_Submission__c
            ];
            System.assertEquals(1, submissions.size(), 'One ESign_Submission__c record should be created');
            System.assertEquals(
                'Signed Application',
                submissions[0].Document_Type__c,
                'Document_Type__c should be the parsed value from template.external_id, not the raw template.name'
            );
            System.assertEquals(
                rawTemplateName,
                submissions[0].Template_Name__c,
                'Template_Name__c should preserve the raw DocuSeal template name'
            );
            System.assertEquals(testAccount.Id, submissions[0].Linked_Account__c, 'Submission should link to the account');
        }
    }

    /**
     * @description Test successful webhook processing for submission archived event
     */
    @isTest
    static void testHandleWebhookSubmissionArchived() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            // Create test ESign_Submission__c record first
            Account testAccount = [SELECT Id FROM Account WHERE Name = 'Test Account' LIMIT 1];

            ESign_Submission__c testSubmission = new ESign_Submission__c(
                Submission_ID__c = '2792407',
                Status__c = 'Sent',
                Recipient_Email__c = 'test@example.com',
                Role__c = 'Submitter',
                Submission_URL__c = 'http://xyz.com',
                Template_Name__c = 'Test Template',
                Document_Type__c = 'Signed Application',
                Linked_Account__c = testAccount.Id
            );
            insert testSubmission;

            // Prepare test request
            RestRequest req = prepareRestRequest('submission.archived');
            RestResponse res = new RestResponse();

            Test.startTest();
            RestContext.request = req;
            RestContext.response = res;

            RI_DocusealWebhookHandler.handleWebhook();
            Test.stopTest();

            // Assertions
            System.assertEquals(200, res.statusCode, 'Response status code should be 200');
            List<Docuseal_Webhook_Entry__c> webhookEntries = [
                SELECT Id, Event_Type__c, Status__c, Submission_ID__c, Event_At__c, Payload__c, External_ID__c, Recipient_Email__c
                FROM Docuseal_Webhook_Entry__c
            ];
            System.assertEquals(1, webhookEntries.size(), 'One webhook entry should be created');
            System.assertEquals('submission.archived', webhookEntries[0].Event_Type__c, 'Event type should match');
            System.assertEquals('Cancelled', webhookEntries[0].Status__c, 'Status should be Cancelled');
            System.assertEquals('2792407', webhookEntries[0].Submission_ID__c, 'Submission ID should match');
            System.assertEquals(testAccount.Id, webhookEntries[0].External_ID__c, 'External ID should match the linked account');
            System.assertEquals('test@example.com', webhookEntries[0].Recipient_Email__c, 'Recipient email should match');
            System.assertNotEquals(null, webhookEntries[0].Event_At__c, 'Event At should not be null');
            System.assertNotEquals(null, webhookEntries[0].Payload__c, 'Payload should be captured');
        }
    }

    /**
     * @description Helper method to prepare RestRequest with test payload
     * @param eventType The event type
     * @return RestRequest The request
     */
    private static RestRequest prepareRestRequest(String eventType) {
        return prepareRestRequest(eventType, 'test-secret-key');
    }

    /**
     * @description Helper method to prepare RestRequest with custom secret
     * @param eventType The event type
     * @param secret The secret
     * @return RestRequest The request
     */
    private static RestRequest prepareRestRequest(String eventType, String secret) {
        RestRequest req = new RestRequest();
        req.httpMethod = 'POST';
        req.headers.put('Auth-Key', secret);
        req.requestBody = Blob.valueOf(createMockPayload(eventType));
        return req;
    }

    /**
     * @description Helper method to create mock webhook payload
     * @param eventType The event type
     * @return String The mock payload
     */
    private static String createMockPayload(String eventType) {
        Account testAccount = [
            SELECT Id
            FROM Account
            WHERE Name = 'Test Account'
        ];

        // Handle submission.archived event with different payload structure
        if (eventType == 'submission.archived') {
            return '{' +
                '"event_type": "submission.archived",' +
                '"timestamp": "2025-08-05T19:08:44.882Z",' +
                '"data": {' +
                '"id": 2792407,' +
                '"archived_at": "2025-08-05T19:08:44.873Z"' +
                '}' +
                '}';
        }

        String mockPayload =
            '{' +
            '"event_type": "' +
            eventType +
            '",' +
            '"timestamp": "2023-01-01T00:00:00Z",' +
            '"data": {' +
            '"email": "test@test.com",' +
            '"submission_id": "test-submission-id",' +
            '"id": "test-submission-id",' +
            '"status": "completed",' +
            '"template": {' +
            '"external_id": "' +
            testAccount.Id +
            '"' +
            (eventType == 'submission.created' ? ',"name":"FDD"' : '') +
            '},' +
            '"opened_at": "2023-01-01T00:00:00Z",' +
            '"declined_at": "2023-01-01T00:00:00Z",' +
            '"completed_at": "2023-01-01T00:00:00Z",' +
            '"decline_reason": "Test decline reason",' +
            '"submitters":[{' +
            '"id":1592696,' +
            '"slug":"ngWLMe5CdLhWzu",' +
            '"name":"AmolTest testAmol",' +
            '"email":"test@test.com",' +
            '"phone":"+19998887776",' +
            '"submission_id":"1194337",' +
            '"external_id":"' + testAccount.Id + '",' +
            '"sent_at":"2025-02-12T11:07:04.994Z",' +
            '"created_at":"2025-02-12T11:07:05.000Z",' +
            '"status":"sent",' +
            '"role":"Recipient"' +
            '}],' +
            '"documents": [' +
            '{' +
            '"name": "Driver Exclusion Documentation",' +
            '"url": "https://test-document-url.com"' +
            '},' +
            '{' +
            '"name": "Signed Application",' +
            '"url": "https://test-document-url.com"' +
            '},' +
            '{' +
            '"name": "UM/UIM Form",' +
            '"url": "https://test-document-url.com"' +
            '},' +
            '{' +
            '"name": "Signed Terrorism Form",' +
            '"url": "https://test-document-url.com"' +
            '},' +
            '{' +
            '"name": "Wind Mitigation Form",' +
            '"url": "https://test-document-url.com"' +
            '},' +
            '{' +
            '"name": "Test Document",' +
            '"url": "https://test-document-url.com"' +
            '},' +
            '{' +
            '"name": "EFT Authorization Form",' +
            '"url": "https://test-document-url.com"' +
            '},' +
            '{' +
            '"name": "Sales Deed",' +
            '"url": "https://test-document-url.com"' +
            '},' +
            '{' +
            '"name": "Multi Policy Discount Proof",' +
            '"url": "https://test-document-url.com"' +
            '},' +
            '{' +
            '"name": "Low Mileage Discount Proof",' +
            '"url": "https://test-document-url.com"' +
            '},' +
            '{' +
            '"name": "Gated Community Discount Proof",' +
            '"url": "https://test-document-url.com"' +
            '},' +
            '{' +
            '"name": "Sprinkler System Discount Proof",' +
            '"url": "https://test-document-url.com"' +
            '},' +
            '{' +
            '"name": "Other Structure Coverage B Exclusion",' +
            '"url": "https://test-document-url.com"' +
            '},' +
            '{' +
            '"name": "Law and Ordinance Coverage Form",' +
            '"url": "https://test-document-url.com"' +
            '},' +
            '{' +
            '"name": "Intake Form",' +
            '"url": "https://test-document-url.com"' +
            '},' +
            '{' +
            '"name": "Property Appraisers Office File",' +
            '"url": "https://test-document-url.com"' +
            '},' +
            '{' +
            '"name": "Permits",' +
            '"url": "https://test-document-url.com"' +
            '},' +
            '{' +
            '"name": "Cancellation",' +
            '"url": "https://test-document-url.com"' +
            '},' +
            '{' +
            '"name": "Subscriber Agreement",' +
            '"url": "https://test-document-url.com"' +
            '}' +
            '],' +
            '"submission":{' +
            '"id":"1153370",' +
            '"status":"completed",' +
            '"url":"https://docuseal.com/e/J1sQMJNDa5ttRd"' +
            '},' +
            '"values":[' +
            '{' +
            '"field":"Signature Field 1",' +
            '"value":"https://docuseal.com/file/WyI0NjBhNTFhfc74ca624858ed81b681/signature.png"' +
            '}' +
            ']' +
            '}' +
            '}';
        return mockPayload;
    }
}
