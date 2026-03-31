/**
 * @description       : Test class for RI_DocuSealSubmissionController
 * @author            : Arijeet
 * @group             : eSign
 * @last modified on  : 09-20-2025
 * @last modified by  : Arijeet
 **/
@isTest
public class RI_DocuSealSubmissionController_TEST {
    private static final String TEST_ACCOUNT_NAME = 'Test Submissions Account';
    /**
     * @description Test data setup method
     */
    @TestSetup
    static void setupTestData() {
        // Create test user
        // User testUser = RI_TestUtility.createAdminUser();

        Id profileId = [SELECT Id FROM Profile WHERE Name = 'RNG Producer'].Id;
        User testUser = RI_TestUtility.createUser('Test', 'UserA', profileId);
        testUser.Username = 'test.user.submissions@yopmail.com';
        testUser.Email = 'test.user.submissions@yopmail.com';
        testUser.Id = null;
        insert testUser;

        Id permSetId = [SELECT Id FROM PermissionSet WHERE Name = 'RNG_Minimal_Access_Permission_Set' LIMIT 1].Id;
        insert new PermissionSetAssignment(AssigneeId = testUser.Id, PermissionSetId = permSetId);

        System.runAs(testUser) {
            Account account = RI_TestUtility.createAccount(TEST_ACCOUNT_NAME);
            insert account;

            VRNA__Policy__c policy = RI_TestUtility.createPolicy(account.Id, null, false);
            policy.VRNA__Agency__c = 'Renegade Insurance LLC';
            policy.VRNA__Branch__c = 'Platform';
            insert policy;
        }
    }

    /**
     * @description Get test user
     * @return User The test user
     */
    static User getTestUser() {
        return [SELECT Id FROM User WHERE Email = 'test.user.submissions@yopmail.com' LIMIT 1];
        // User testUser = [SELECT Id FROM User WHERE Username = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        // return testUser;
    }

    /**
     * @description Get test account
     * @return Account The test account
     */
    static Account getTestAccount() {
        return [SELECT Id, Name, VRNA__Email__c FROM Account WHERE Name = :TEST_ACCOUNT_NAME LIMIT 1];
    }

    /**
     * @description Get test policy
     * @return VRNA__Policy__c The test policy
     */
    static VRNA__Policy__c getTestPolicy() {
        return [
            SELECT Id, vrna__Account__c
            FROM VRNA__Policy__c
            WHERE vrna__Account__r.name = :TEST_ACCOUNT_NAME
            LIMIT 1
        ];
    }

    /**
     * @description Mock class for HTTP callouts with configurable error responses
     */
    private class DocuSealMockHttpCallout implements HttpCalloutMock {
        private Boolean shouldReturnError = false;

        /**
         * @description Constructor for normal successful responses
         */
        public DocuSealMockHttpCallout() {
            this.shouldReturnError = false;
        }

        /**
         * @description Constructor for error responses
         * @param shouldReturnError Whether to return error responses
         */
        public DocuSealMockHttpCallout(Boolean shouldReturnError) {
            this.shouldReturnError = shouldReturnError;
        }

        /**
         * @description Responds to the HTTP request
         * @param req The HTTP request
         * @return HttpResponse The response
         */
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();

            if (req.getMethod() == 'POST' && req.getEndpoint().contains('submissions')) {
                res.setStatusCode(200);
                res.setBody('{"success": true, "submissionId": "12345"}');
            } else if (req.getMethod() == 'GET' && req.getEndpoint().contains('sample.pdf')) {
                res.setStatusCode(200);
                res.setBody('Mock PDF Content');
            } else if (req.getMethod() == 'DELETE' && req.getEndpoint().contains('submissions')) {
                if (shouldReturnError) {
                    res.setStatusCode(500);
                    res.setBody('{"error": "Internal server error"}');
                } else {
                    res.setStatusCode(200);
                    res.setBody('{"success": true, "message": "Submission recalled successfully"}');
                }
            } else {
                res.setStatusCode(404);
                res.setBody('{"error": "Endpoint not found"}');
            }
            return res;
        }
    }

    @isTest
    static void testCreateSubmission() {
        System.runAs(getTestUser()) {
            RI_DocuSeal_Creds__c testCred = new RI_DocuSeal_Creds__c(
                webhook_key__c = 'testWebhookKey',
                key__c = 'adminKey',
                adminEmail__c = 'admin@renegadeinsurance.com'
            );
            insert testCred;
            Test.setMock(HttpCalloutMock.class, new DocuSealMockHttpCallout());

            // Prepare test data
            String templateId = 'template123';
            String externalId = 'externalId123';
            List<Map<String, Object>> submitterDetails = new List<Map<String, Object>>{
                new Map<String, Object>{
                    'email' => 'test1@example.com',
                    'name' => 'Test User 1',
                    'role' => 'Signer',
                    'phone' => '1234567890',
                    'values' => new Map<String, Object>{ 'key1' => 'value1' },
                    'fields' => new List<Object>{ 'field1' },
                    'sendEmail' => true,
                    'sendSms' => false
                }
            };
            Map<String, Object> additionalConfig = new Map<String, Object>{
                'order' => 'preserved',
                'message' => 'Please sign the document',
                'bcc_completed' => 'bcc@example.com',
                'reply_to' => 'reply@example.com'
            };

            // Call the method
            Test.startTest();
            String response = RI_DocuSealSubmissionController.createSubmission(
                templateId,
                externalId,
                submitterDetails,
                additionalConfig
            );
            Test.stopTest();

            // Verify the result
            System.assertNotEquals(null, response, 'Response should not be null');
        }
    }

    @isTest
    static void testFetchPDF() {
        System.runAs(getTestUser()) {
            RI_DocuSeal_Creds__c testCred = new RI_DocuSeal_Creds__c(
                webhook_key__c = 'testWebhookKey',
                key__c = 'adminKey',
                adminEmail__c = 'admin@renegadeinsurance.com'
            );
            insert testCred;
            Test.setMock(HttpCalloutMock.class, new DocuSealMockHttpCallout());

            String pdfUrl = 'https://api.docuseal.com/sample.pdf';

            // Call the method
            Test.startTest();
            String pdfContent = RI_DocuSealSubmissionController.fetchPDF(pdfUrl);
            Test.stopTest();

            // Verify the result
            System.assertNotEquals(null, pdfContent, 'PDF content should not be null');
        }
    }

    @isTest
    static void testGetSubmissions() {
        System.runAs(getTestUser()) {
            Account account = getTestAccount();
            VRNA__Policy__c policy = getTestPolicy();

            List<ESign_Submission__c> submissions = new List<ESign_Submission__c>{
                new ESign_Submission__c(
                    Linked_Policy__c = policy.Id,
                    Recipient_Name__c = 'John Doe',
                    Status__c = 'Completed',
                    Document_Type__c = 'Policy Document',
                    Completed_At__c = DateTime.now(),
                    Sent_At__c = DateTime.now().addDays(-1),
                    Recipient_Email__c = 'test@test.com',
                    Role__c = 'test',
                    Submission_URL__c = 'https://example.com/',
                    Template_Name__c = 'test'
                ),
                new ESign_Submission__c(
                    Linked_Policy__c = policy.Id,
                    Recipient_Name__c = 'Jane Smith',
                    Status__c = 'Sent',
                    Document_Type__c = 'Application Form',
                    Sent_At__c = DateTime.now().addDays(-2),
                    Recipient_Email__c = 'test@test.com',
                    Role__c = 'test',
                    Submission_URL__c = 'https://example.com/',
                    Template_Name__c = 'test'
                ),
                new ESign_Submission__c(
                    Linked_Account__c = account.Id,
                    Recipient_Name__c = account.Name,
                    Recipient_Email__c = account.VRNA__Email__c,
                    Role__c = 'test',
                    Template_Name__c = 'test',
                    Status__c = 'Sent',
                    Document_Type__c = 'Account Form',
                    Sent_At__c = DateTime.now().addDays(-3)
                )
            };
            insert submissions;

            Test.startTest();
            // Test cacheable method with Policy
            List<ESign_Submission__c> policySubmissions = RI_DocuSealSubmissionController.getSubmissions(policy.Id);
            // Test non-cacheable method with Account
            List<ESign_Submission__c> accountSubmissions = RI_DocuSealSubmissionController.getSubmissionsNonCacheable(
                account.Id
            );
            Test.stopTest();

            // Verify the result
            System.assertEquals(2, policySubmissions.size(), 'Expected 2 submissions');
            System.assertEquals('John Doe', policySubmissions[0].Recipient_Name__c, 'First submission does not match');
            System.assertEquals(
                'Jane Smith',
                policySubmissions[1].Recipient_Name__c,
                'Second submission does not match'
            );
            System.assert(
                policySubmissions[0].Sent_At__c > policySubmissions[1].Sent_At__c,
                'Results are not ordered correctly by Sent_At__c'
            );

            System.assertEquals(1, accountSubmissions.size(), 'Expected 1 submission');
            System.assertEquals(account.Name, accountSubmissions[0].Recipient_Name__c, 'Submission does not match');
            System.assertEquals(
                account.VRNA__Email__c,
                accountSubmissions[0].Recipient_Email__c,
                'Submission does not match'
            );
            System.assertEquals('Account Form', accountSubmissions[0].Document_Type__c, 'Submission does not match');
            System.assertEquals('Sent', accountSubmissions[0].Status__c, 'Submission does not match');
        }
    }

    @isTest
    static void testGetSubmissionsForInvalidParent() {
        System.runAs(getTestUser()) {
            Test.startTest();
            try {
                RI_DocuSealSubmissionController.getSubmissions('XYZRandomParent');
                System.assert(false, 'Expected exception');
            } catch (Exception e) {
                System.assert(e.getMessage() != null, 'Expected exception was thrown: ' + e.getMessage());
            }
            Test.stopTest();
        }
    }

    @isTest
    static void testRecallSubmission() {
        System.runAs(getTestUser()) {
            // Create test credentials
            RI_DocuSeal_Creds__c testCred = new RI_DocuSeal_Creds__c(
                webhook_key__c = 'testWebhookKey',
                key__c = 'adminKey',
                adminEmail__c = 'admin@renegadeinsurance.com'
            );
            insert testCred;

            // Create test submission record
            ESign_Submission__c testSubmission = new ESign_Submission__c(
                Linked_Account__c = getTestAccount().Id,
                Recipient_Email__c = getTestAccount().VRNA__Email__c,
                Recipient_Name__c = getTestAccount().Name,
                Status__c = 'Sent',
                Document_Type__c = 'Test Document',
                Role__c = 'Signer',
                Submission_ID__c = 'TEST-SUBMISSION-001',
                Submission_URL__c = 'https://example.com',
                Template_Name__c = 'Test Template'
            );
            insert testSubmission;

            // Set up mock
            Test.setMock(HttpCalloutMock.class, new DocuSealMockHttpCallout());

            // Call the method
            Test.startTest();
            try {
                List<ESign_Submission__c> submissions = RI_DocuSealSubmissionController.getSubmissions(
                    getTestAccount().Id
                );
                RI_DocuSealSubmissionController.recallSubmission(submissions[0].Submission_ID__c);
                // Method executed without exception — verified by the status assertion below
            } catch (Exception e) {
                System.assert(false, 'Unexpected exception: ' + e.getMessage());
            }
            Test.stopTest();

            // Verify the submission status was updated to Cancelled
            ESign_Submission__c updatedSubmission = [
                SELECT Status__c
                FROM ESign_Submission__c
                WHERE Submission_ID__c = 'TEST-SUBMISSION-001'
            ];
            System.assertEquals('Cancelled', updatedSubmission.Status__c, 'Status should be updated to Cancelled');
        }
    }

    @isTest
    static void testGetDocumentUrls() {
        System.runAs(getTestUser()) {
            // Create a test ESign_Submission__c and Docuseal_Webhook_Entry__c records
            String submissionId = 'TEST-SUBMISSION-005';
            List<Docuseal_Webhook_Entry__c> webhookEntries = new List<Docuseal_Webhook_Entry__c>{
                new Docuseal_Webhook_Entry__c(
                    Submission_ID__c = submissionId,
                    Document_Type__c = 'Policy Document',
                    Document_URL__c = 'https://example.com/policy-document.pdf',
                    Event_Type__c = 'form.completed',
                    Status__c = 'Sent',
                    Event_At__c = Date.today(),
                    External_Id__c = '12345'
                ),
                new Docuseal_Webhook_Entry__c(
                    Submission_ID__c = submissionId,
                    Document_Type__c = 'Application Form',
                    Document_URL__c = 'https://example.com/application-form.pdf',
                    Event_Type__c = 'form.completed',
                    Status__c = 'Sent',
                    Event_At__c = Date.today(),
                    External_Id__c = '12345'
                )
            };

            insert webhookEntries;

            // Call the method
            Test.startTest();
            List<Map<String, String>> documentUrls = RI_DocuSealSubmissionController.getDocumentUrls(submissionId);
            Test.stopTest();

            // Verify the result
            System.assertEquals(2, documentUrls.size(), 'Expected 2 document URLs');
            System.assertEquals(
                'https://example.com/policy-document.pdf',
                documentUrls[0].get('Policy Document'),
                'Policy Document URL does not match'
            );
            System.assertEquals(
                'https://example.com/application-form.pdf',
                documentUrls[1].get('Application Form'),
                'Application Form URL does not match'
            );
        }
    }
}
