/**
 * @description       : 
 * @author            : Arijeet
 * @group             : 
 * @last modified on  : 01-23-2025
 * @last modified by  : ChangeMeIn@UserSettingsUnder.SFDoc
**/
@isTest
private class RI_DocuSealService_Test {

    /**
     * Test Setup Method
     * Prepares test data for various test scenarios
     */
    @testSetup
    static void setupTestData() {
        // Create test Account
        Account testAccount = new Account(
            Name = 'Test Account',
            Phone = '1234567890'
        );
        insert testAccount;

        // Create test Policy
        VRNA__Policy__c testPolicy = new VRNA__Policy__c(
            Name = 'Test Policy',
            VRNA__Account__c = testAccount.Id
        );
        insert testPolicy;
    }

    /**
     * Test createSubmissions method
     * Validates successful submission creation
     */
    @isTest
    static void testCreateSubmissions() {
        
        Account testAccount = [
        SELECT Id, VRNA__External_ID__c 
        FROM Account 
        WHERE Name = 'Test Account'
    	];
        
        // Prepare test data
        String submissionId = 'TEST-SUBMISSION-001';
        String templateName = 'FDD';
        String externalId = testAccount.Id;
        String documentType = 'Agreement';
        
        // Create test submitter details
        RI_DocuSealWebhookHandler.SubmissionDetails submitter = new RI_DocuSealWebhookHandler.SubmissionDetails();
        
        submitter.id = 'test-id';
        submitter.external_id = 'test-external-id';
        submitter.name = 'John Doe';
        submitter.email = 'john@example.com';
        submitter.phone = '+1234567890';
        submitter.role = 'Recipient';
        submitter.status = 'sent';
        submitter.created_at = System.now();
        submitter.opened_at = System.now();
        submitter.sent_at = System.now();
        submitter.slug = 'test-slug';
        submitter.values = new List<RI_DocuSealWebhookHandler.FieldValue>();
        submitter.metadata = new Map<String, Object>();
        
        // Create test submitter details
        List<RI_DocuSealWebhookHandler.SubmissionDetails> submitters = 
            new List<RI_DocuSealWebhookHandler.SubmissionDetails>{
                submitter
            };

        Test.startTest();
        RI_DocuSealService.createSubmissions(
            submissionId, 
            templateName, 
            externalId, 
            documentType, 
            JSON.serialize(submitters)
        );
        Test.stopTest();

        // Assert submission was created
        List<ESign_Submission__c> createdSubmissions = [
            SELECT Id, Submission_ID__c 
            FROM ESign_Submission__c 
            WHERE Submission_ID__c = :submissionId
        ];
        
        System.assertEquals(1, createdSubmissions.size(), 'Submission should be created');
    }

    /**
     * Test updateSubmissionViewed method
     */
    @isTest
    static void testUpdateSubmissionViewed() {
       // Create a test submission
        ESign_Submission__c testSubmission = new ESign_Submission__c(
            Submission_ID__c = 'TEST-SUBMISSION-002',
            Recipient_Name__c = 'Test User',
            Recipient_Email__c = 'test@example.com',
            Role__c = 'Recipient',
            Submission_URL__c = 'https://example.com',
            Template_Name__c = 'Test Template',
            Document_Type__c = 'Agreement',
            Status__c = 'sent'
        );
        insert testSubmission;

        Test.startTest();
        RI_DocuSealService.updateSubmissionViewed(
            'TEST-SUBMISSION-002', 
            System.now(), 
            'viewed'
        );
        Test.stopTest();

        // Retrieve updated submission
        ESign_Submission__c updatedSubmission = [
            SELECT Status__c, Opened_At__c 
            FROM ESign_Submission__c 
            WHERE Submission_ID__c = 'TEST-SUBMISSION-002'
        ];

        System.assertEquals('Viewed', updatedSubmission.Status__c, 'Status should be updated');
        System.assertNotEquals(null, updatedSubmission.Opened_At__c, 'Opened at should be set');
    }

    /**
     * Test updateSubmissionStatus method
     */
    @isTest
    static void testUpdateSubmissionStatus() {
       // Create a test submission
        ESign_Submission__c testSubmission = new ESign_Submission__c(
            Submission_ID__c = 'TEST-SUBMISSION-003',
            Recipient_Email__c = 'test@example.com',
            Role__c = 'Recipient',
            Submission_URL__c = 'https://example.com',
            Template_Name__c = 'Test Template',
            Document_Type__c = 'Agreement',
            Status__c = 'sent'
        );
        insert testSubmission;
 

        Test.startTest();
        RI_DocuSealService.updateSubmissionStatus(
            'TEST-SUBMISSION-003', 
            'Awaiting'
        );
        Test.stopTest();

        // Retrieve updated submission
        ESign_Submission__c updatedSubmission = [
            SELECT Status__c 
            FROM ESign_Submission__c 
            WHERE Submission_ID__c = 'TEST-SUBMISSION-003'
        ];

        System.assertEquals('Awaiting', updatedSubmission.Status__c, 'Status should be updated');
    }

    /**
     * Test exception scenarios
     */
    @isTest
    static void testExceptionScenarios() {
        // Test invalid submission ID
        try {
            RI_DocuSealService.updateSubmissionStatus('INVALID-ID', 'test');
            System.assert(false, 'Exception should have been thrown');
        } catch (RI_DocuSealService.RI_DocuSealException e) {
            System.assert(true, 'Correct exception thrown');
        }

        // Test invalid JSON for createSubmissions
        try {
            RI_DocuSealService.createSubmissions(
                'TEST-ID', 
                'Template', 
                '001Test', 
                'Type', 
                'Invalid JSON'
            );
            System.assert(false, 'Exception should have been thrown');
        } catch (Exception e) {
            System.assert(true, 'Exception correctly handled');
        }
    }
}