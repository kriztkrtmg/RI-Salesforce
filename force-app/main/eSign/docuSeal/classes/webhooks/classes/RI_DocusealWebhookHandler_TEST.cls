/**
 * @description Test class for RI_DocusealWebhookHandler, covering webhook event processing and record updates.
 * @author            : Arijeet
 * @group             : eSign
 * @last modified on  : 06-06-2025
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

    /**
     * @description Test successful webhook processing for form viewed event
     */
    @isTest
    static void testHandleWebhookFormViewed() {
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

    /**
     * @description Test successful webhook processing for form declined event
     */
    @isTest
    static void testHandleWebhookFormDeclined() {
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

    /**
     * @description Test successful webhook processing for form completed event
     */
    @isTest
    static void testHandleWebhookFormCompleted() {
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

    /**
     * @description Test successful webhook processing for submission created event
     */
    @isTest
    static void testHandleWebhookSubmissionCreated() {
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
        List<Docuseal_Webhook_Entry__c> webhookEntries = [
            SELECT Id, Event_Type__c, Status__c, Document_Type__c, Document_URL__c , External_Id__c
            FROM Docuseal_Webhook_Entry__c
        ];
        // System.assertEquals(1, webhookEntries.size(), 'One webhook entries should be created');
        // System.assertEquals('submission.created', webhookEntries[0].Event_Type__c, 'Event type should match');
    }

    /**
     * @description Helper method to prepare RestRequest with test payload
     * @param eventType The event type.
     * @return RestRequest The prepared RestRequest.
     */
    private static RestRequest prepareRestRequest(String eventType) {
        return prepareRestRequest(eventType, 'test-secret-key');
    }

    /**
     * @description Helper method to prepare RestRequest with custom secret
     * @param eventType The event type.
     * @param secret The secret key.
     * @return RestRequest The prepared RestRequest.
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
     * @param eventType The event type.
     * @return String The mock webhook payload.
     */
    private static String createMockPayload(String eventType) {
        
        Account testAccount = [
            SELECT Id 
            FROM Account 
            WHERE Name = 'Test Account'
            ];
        
        String mockPayload = '{' +
            '"event_type": "' + eventType + '",' +
            '"timestamp": "2023-01-01T00:00:00Z",' +
            '"data": {' +
                '"email": "test@test.com",' +
                '"submission_id": "test-submission-id",' +
                '"status": "completed",' +
                '"template": {' +
                    '"external_id": "'+ testAccount.Id + '"'+
                    (eventType == 'submission.created'? ',"name":"FDD"': '') +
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
                '"submission":{'+
                    '"id":"1153370",' +
                    '"status":"completed",' + 
                    '"url":"https://docuseal.com/e/J1sQMJNDa5ttRd"'+
                '},'+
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