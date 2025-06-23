/**
 * @description       : Test class for RI_DocuSealSubmissionController
 * @author            : Arijeet
 * @group             : eSign
 * @last modified on  : 06-19-2025
 * @last modified by  : Arijeet
 **/
@isTest
public class RI_DocuSealSubmissionController_TEST {
    /**
     * @description Mock class for HTTP callouts
     */
    private class DocuSealMockHttpCallout implements HttpCalloutMock {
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
            } else {
                res.setStatusCode(404);
                res.setBody('{"error": "Endpoint not found"}');
            }
            return res;
        }
    }

    @isTest
    static void testCreateSubmission() {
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

    @isTest
    static void testFetchPDF() {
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

    /*
	@isTest
	static void testGetSubmissions() {
		// Create a test Policy and ESign_Submission__c records
		Account account = RI_TestUtility.createAccount('TestA Account');
		account.VRNA__Email__c = 'account.a@yopmail.com';
		account.Phone = '9998881111';
		account.Agency__c = 'Renegade Insurance LLC';
		account.Branch__c = 'Platform';
		account.Id = null;
		insert account;

		VRNA__Policy__c policy = RI_TestUtility.createPolicy(account.Id, null, false);
		policy.VRNA__Agency__c = 'Renegade Insurance LLC';
		policy.VRNA__Branch__c = 'Platform';
		insert policy;

		String policyId = policy.Id;
		List<ESign_Submission__c> submissions = new List<ESign_Submission__c>{
			new ESign_Submission__c(
				Linked_Policy__c = policyId,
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
				Linked_Policy__c = policyId,
				Recipient_Name__c = 'Jane Smith',
				Status__c = 'Sent',
				Document_Type__c = 'Application Form',
				Sent_At__c = DateTime.now().addDays(-2),
				Recipient_Email__c = 'test@test.com',
				Role__c = 'test',
				Submission_URL__c = 'https://example.com/',
				Template_Name__c = 'test'
			)
		};

		insert submissions;

		// Call the method
		Test.startTest();
		List<ESign_Submission__c> result = RI_DocuSealSubmissionController.getSubmissions(policyId);
		Test.stopTest();

		// Verify the result
		System.assertEquals(2, result.size(), 'Expected 2 submissions');
		System.assertEquals('John Doe', result[0].Recipient_Name__c, 'First submission does not match');
		System.assertEquals('Jane Smith', result[1].Recipient_Name__c, 'Second submission does not match');
		System.assert(result[0].Sent_At__c > result[1].Sent_At__c, 'Results are not ordered correctly by Sent_At__c');
	}

	@isTest
	static void testGetDocumentUrls() {
		// Create a test ESign_Submission__c and Docuseal_Webhook_Entry__c records
		String submissionId = 'submission123';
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
		Map<String, String> documentUrls = RI_DocuSealSubmissionController.getDocumentUrls(submissionId);
		Test.stopTest();

		// Verify the result
		System.assertEquals(2, documentUrls.size(), 'Expected 2 document URLs');
		System.assertEquals(
			'https://example.com/policy-document.pdf',
			documentUrls.get('Policy Document'),
			'Policy Document URL does not match'
		);
		System.assertEquals(
			'https://example.com/application-form.pdf',
			documentUrls.get('Application Form'),
			'Application Form URL does not match'
		);
	}
		*/
}
