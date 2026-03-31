/**
 * @description       : Test class for RI_DocuSealService
 * @author            : Arijeet
 * @group             : eSign
 * @last modified on  : 09-21-2025
 * @last modified by  : Arijeet
 **/
@isTest
private class RI_DocuSealService_TEST {
    private static final String TEST_ACCOUNT_NAME = 'Test Docuseal Test Account';

    /**
     * @description Test Setup Method
     * @description Prepares test data for various test scenarios
     */
    @testSetup
    static void setupTestData() {
        // Create test user
        User testUser = RI_TestUtility.createAdminUser();

        System.runAs(testUser) {
            // Create test Account
            Account testAccount = new Account(Name = TEST_ACCOUNT_NAME, Phone = '1234567890');
            insert testAccount;

            // Create test Policy
            VRNA__Policy__c testPolicy = new VRNA__Policy__c(Name = 'Test Policy', VRNA__Account__c = testAccount.Id);
            insert testPolicy;

            // Create Document_Mapper__c records for field mapping tests
            List<Document_Mapper__c> mappers = new List<Document_Mapper__c>();

            Document_Mapper__c driverExclusionMapper = new Document_Mapper__c(
                Document_Label__c = 'Driver Exclusion Documentation',
                VDocs_GenCode__c = 'AUTODREXL',
                Parent_Field_API_Name__c = 'Any_excluded_drivers__c',
                Applicable_sObject_Type__c = 'VRNA__Policy__c'
            );
            mappers.add(driverExclusionMapper);

            Document_Mapper__c umUimMapper = new Document_Mapper__c(
                Document_Label__c = 'UM/UIM Form',
                VDocs_GenCode__c = 'SIGNUMUIM',
                Parent_Field_API_Name__c = 'UM_UIM_is_rejected__c',
                Applicable_sObject_Type__c = 'VRNA__Policy__c'
            );
            mappers.add(umUimMapper);

            if (!mappers.isEmpty()) {
                insert mappers;
            }
        }
    }

    /**
     * @description Get test user
     * @return User The test user
     */
    static User getTestUser() {
        User testUser = [SELECT Id FROM User WHERE Username = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        return testUser;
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
     * @description Test createSubmissions method
     * @description Validates successful submission creation
     */
    @isTest
    static void testCreateSubmissions() {
        System.runAs(getTestUser()) {
            Account testAccount = getTestAccount();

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
            submitter.metadata = new Map<String, Object>();

            // Create test submitter details
            List<RI_DocuSealWebhookHandler.SubmissionDetails> submitters = new List<RI_DocuSealWebhookHandler.SubmissionDetails>{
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
    }

    /**
     * @description Test updateSubmissionStatus method
     */
    @isTest
    static void testUpdateSubmissionStatus() {
        System.runAs(getTestUser()) {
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
            RI_DocuSealService.updateSubmissionStatus('TEST-SUBMISSION-003', 'Awaiting');
            Test.stopTest();

            // Retrieve updated submission
            ESign_Submission__c updatedSubmission = [
                SELECT Status__c
                FROM ESign_Submission__c
                WHERE Submission_ID__c = 'TEST-SUBMISSION-003'
            ];

            System.assertEquals('Awaiting', updatedSubmission.Status__c, 'Status should be updated');
        }
    }

    /**
     * @description Test updateParentRecordOnDocumentCompletion with invalid document type
     */
    @isTest
    static void testUpdateParentRecordOnDocumentCompletionInvalidDocumentType() {
        System.runAs(getTestUser()) {
            VRNA__Policy__c testPolicy = getTestPolicy();

            Test.startTest();
            // This should not throw an exception, but should log and return gracefully
            RI_DocuSealService.updateParentRecordOnDocumentCompletion(
                'Invalid Document Type',
                testPolicy.Id,
                'VRNA__Policy__c'
            );
            Test.stopTest();

            // Verify the field was not updated
            VRNA__Policy__c updatedPolicy = [
                SELECT Signed_Application_provided__c
                FROM VRNA__Policy__c
                WHERE Id = :testPolicy.Id
            ];

            System.assertEquals(
                null,
                updatedPolicy.Signed_Application_provided__c,
                'Policy field should remain unchanged'
            );
        }
    }

    /**
     * @description Test updateParentRecordOnDocumentCompletion with invalid parameters
     */
    @isTest
    static void testUpdateParentRecordOnDocumentCompletionForInvalidParams() {
        System.runAs(getTestUser()) {
            VRNA__Policy__c testPolicy = getTestPolicy();

            Test.startTest();
            // Test with blank document type
            RI_DocuSealService.updateParentRecordOnDocumentCompletion('', testPolicy.Id, 'VRNA__Policy__c');

            // Test with blank parent ID
            RI_DocuSealService.updateParentRecordOnDocumentCompletion('Signed Application', '', 'VRNA__Policy__c');

            // Test with blank object type
            RI_DocuSealService.updateParentRecordOnDocumentCompletion('Signed Application', testPolicy.Id, '');

            // Test with invalid object type
            RI_DocuSealService.updateParentRecordOnDocumentCompletion(
                'Signed Application',
                testPolicy.Id,
                'InvalidObjectType'
            );

            Test.stopTest();

            // Verify no fields were updated
            VRNA__Policy__c updatedPolicy = [
                SELECT Signed_Application_provided__c
                FROM VRNA__Policy__c
                WHERE Id = :testPolicy.Id
            ];

            System.assertEquals(
                null,
                updatedPolicy.Signed_Application_provided__c,
                'Policy field should remain unchanged'
            );
        }
    }

    /**
     * @description Test updateParentRecordOnDocumentCompletion with multiple document types for Policy
     */
    @isTest
    static void testUpdateParentRecordOnDocumentCompletionMultipleDocumentTypesPolicy() {
        System.runAs(getTestUser()) {
            VRNA__Policy__c testPolicy = getTestPolicy();

            Test.startTest();
            // Test multiple document types
            RI_DocuSealService.updateParentRecordOnDocumentCompletion(
                'Driver Exclusion Documentation',
                testPolicy.Id,
                'VRNA__Policy__c'
            );
            RI_DocuSealService.updateParentRecordOnDocumentCompletion('UM/UIM Form', testPolicy.Id, 'VRNA__Policy__c');
            Test.stopTest();

            // Verify all fields were updated
            VRNA__Policy__c updatedPolicy = [
                SELECT Any_excluded_drivers__c, UM_UIM_is_rejected__c
                FROM VRNA__Policy__c
                WHERE Id = :testPolicy.Id
            ];

            System.assertEquals(
                'Yes',
                updatedPolicy.Any_excluded_drivers__c,
                'Any_excluded_drivers__c should be updated'
            );
            System.assertEquals('Yes', updatedPolicy.UM_UIM_is_rejected__c, 'UM_UIM_is_rejected__c should be updated');
        }
    }

    /**
     * @description Test exception scenarios
     */
    @isTest
    static void testExceptionScenarios() {
        System.runAs(getTestUser()) {
            // Test invalid submission ID
            try {
                RI_DocuSealService.updateSubmissionStatus('INVALID-ID', 'test');
                System.assert(false, 'Exception should have been thrown');
            } catch (RI_DocuSealService.RI_DocuSealException e) {
                System.assert(e.getMessage() != null, 'Expected RI_DocuSealException was thrown: ' + e.getMessage());
            }

            // Test invalid JSON for createSubmissions
            try {
                RI_DocuSealService.createSubmissions('TEST-ID', 'Template', '001Test', 'Type', 'Invalid JSON');
                System.assert(false, 'Exception should have been thrown');
            } catch (Exception e) {
                System.assert(e.getMessage() != null, 'Expected exception was thrown: ' + e.getMessage());
            }
        }
    }
}
