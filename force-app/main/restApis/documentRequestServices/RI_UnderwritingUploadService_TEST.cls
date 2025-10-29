/**
 * @description Test class for RI_UnderwritingUploadService and related changes in RI_CustomObjectUploadFactory and RI_InboundDocumentUploadService
 * @author Sumee
 * @group Document Upload Services
 * @last modified on 22-09-2025
 * @see RI_UnderwritingUploadService
 * @see RI_CustomObjectUploadFactory
 * @see RI_InboundDocumentUploadService
 * @see RI_UnderwritingTestUtility
 **/
@isTest
public class RI_UnderwritingUploadService_TEST {
    private static User adminUser;
    private static Account testAccount;
    private static VRNA__Policy__c testPolicy;
    private static Underwriting_Submission__c testUnderwritingSubmission;

    /**
     * @description Sets up test data including user, account, policy, and underwriting submission using test utilities
     */
    @testSetup
    static void setupTestData() {
        // Create test user
        Id profileId = [SELECT Id FROM Profile WHERE Name = 'RNG Producer'].Id;
        adminUser = RI_TestUtility.createUser('test', 'admin', profileId);
        adminUser.Id = null;
        insert adminUser;

        // Create test account
        testAccount = RI_TestUtility.createAccount('Test Account');
        testAccount.Id = null;
        insert testAccount;

        // Create test policy
        testPolicy = RI_TestUtility.createPolicy(testAccount.Id, null, false);
        testPolicy.VRNA__Department__c = 'Personal';
        insert testPolicy;

        // Create test underwriting submission using RI_UnderwritingTestUtility
        testUnderwritingSubmission = RI_UnderwritingTestUtility.createUnderwritingSubmission(testPolicy.Id);
        testUnderwritingSubmission.Account__c = testAccount.Id;
        // Ensure all required fields are set to avoid validation rule failures
        // Note: Name field is auto-generated, so we don't set it manually
        insert testUnderwritingSubmission;

        // Create test note for noteId testing
        RI_Notes__c testNote = new RI_Notes__c(
            Content__c = 'Test content',
            Underwriting_Submission__c = testUnderwritingSubmission.Id
        );
        insert testNote;
    }

    /**
     * @description Tests successful creation of underwriting submission upload request with all fields populated
     * @see RI_UnderwritingUploadService.createUnderwritingSubmissionUploadRequest
     */
    @isTest
    static void testCreateUnderwritingSubmissionSuccess() {
        // Get test data
        Underwriting_Submission__c uwSubmission = [
            SELECT Id, Name, Account__c, Account__r.Name, Policy__c, Policy__r.Name
            FROM Underwriting_Submission__c
            LIMIT 1
        ];
        User testUser = [SELECT Id, FirstName, LastName FROM User WHERE FirstName = 'test' LIMIT 1];

        // Create request body
        RI_IncomingDocumentUploadRequest requestBody = new RI_IncomingDocumentUploadRequest();
        requestBody.parentId = uwSubmission.Id;
        requestBody.documentTypeCode = 'OTH';
        requestBody.documentTypeLabel = 'Other Document';
        requestBody.attachmentType = 'PDF';
        requestBody.attachmentLabel = 'Test Document';
        requestBody.attachmentBlob = 'testBlob';
        requestBody.notes = 'Test notes';
        requestBody.shareWithAgent = true;

        Test.startTest();
        RI_VDocUploadFileRequest uploadRequest = RI_UnderwritingUploadService.createUnderwritingSubmissionUploadRequest(
            requestBody,
            testUser
        );
        Test.stopTest();

        // Assertions
        System.assertNotEquals(null, uploadRequest, 'Upload request should not be null');
        System.assertEquals(uwSubmission.Account__c, uploadRequest.accountId, 'Account ID should match');
        System.assertEquals(uwSubmission.Account__r.Name, uploadRequest.accountName, 'Account name should match');
        System.assertEquals(testUser.Id, uploadRequest.userId, 'User ID should match');
        System.assertEquals(
            (testUser.FirstName + ' ' + testUser.LastName).trim(),
            uploadRequest.addWho,
            'Add who should match'
        );
        System.assertEquals('PDF', uploadRequest.fileType, 'File type should match');
        System.assertEquals(
            uwSubmission.Name + ' - ' + requestBody.documentTypeLabel,
            uploadRequest.fileDesc,
            'File description should match'
        );
        System.assertEquals('OTH', uploadRequest.fileCode, 'File code should match');
        System.assertEquals('Test Document', uploadRequest.fileName, 'File name should match');
        System.assertEquals('testBlob', uploadRequest.file, 'File blob should match');
        System.assertEquals('Test notes', uploadRequest.notes, 'Notes should match');
        System.assertEquals('Policy', uploadRequest.cabinetId, 'Cabinet ID should match');
        System.assertEquals(
            uwSubmission.Id,
            uploadRequest.underwritingSubmissionId,
            'Underwriting submission ID should match'
        );
        System.assertEquals(
            uwSubmission.Policy__c,
            uploadRequest.policyId,
            'Policy ID should match for shared documents'
        );
        System.assertEquals(
            uwSubmission.Policy__r.Name,
            uploadRequest.policyName,
            'Policy name should match for shared documents'
        );
    }

    /**
     * @description Tests creation of underwriting submission upload request with noteId for document linking
     * @see RI_UnderwritingUploadService.createUnderwritingSubmissionUploadRequest
     */
    @isTest
    static void testCreateUnderwritingSubmissionWithNoteId() {
        // Get test data
        Underwriting_Submission__c uwSubmission = [
            SELECT Id, Name, Account__c, Account__r.Name, Policy__c, Policy__r.Name
            FROM Underwriting_Submission__c
            LIMIT 1
        ];
        User testUser = [SELECT Id, FirstName, LastName FROM User WHERE FirstName = 'test' LIMIT 1];

        // Create request body with noteId
        RI_IncomingDocumentUploadRequest requestBody = new RI_IncomingDocumentUploadRequest();
        requestBody.parentId = uwSubmission.Id;
        requestBody.documentTypeCode = 'OTH';
        requestBody.documentTypeLabel = 'Other Document';
        requestBody.attachmentType = 'PDF';
        requestBody.attachmentLabel = 'Test Document';
        requestBody.attachmentBlob = 'testBlob';
        requestBody.notes = 'Test notes';
        requestBody.shareWithAgent = false;
        // Get test note ID
        RI_Notes__c testNote = [SELECT Id FROM RI_Notes__c LIMIT 1];
        requestBody.noteId = testNote.Id;

        Test.startTest();
        RI_VDocUploadFileRequest uploadRequest = RI_UnderwritingUploadService.createUnderwritingSubmissionUploadRequest(
            requestBody,
            testUser
        );
        Test.stopTest();

        // Assertions
        System.assertNotEquals(null, uploadRequest, 'Upload request should not be null');
        System.assertEquals(testNote.Id, uploadRequest.noteId, 'Note ID should be set');
        System.assertEquals(null, uploadRequest.policyId, 'Policy ID should be null when not sharing with agent');
        System.assertEquals(null, uploadRequest.policyName, 'Policy name should be null when not sharing with agent');
    }

    /**
     * @description Tests creation of underwriting submission upload request when notes are not provided
     * @see RI_UnderwritingUploadService.createUnderwritingSubmissionUploadRequest
     */
    @isTest
    static void testCreateUnderwritingSubmissionNoNotes() {
        // Get test data
        Underwriting_Submission__c uwSubmission = [
            SELECT Id, Name, Account__c, Account__r.Name, Policy__c, Policy__r.Name
            FROM Underwriting_Submission__c
            LIMIT 1
        ];
        User testUser = [SELECT Id, FirstName, LastName FROM User WHERE FirstName = 'test' LIMIT 1];

        // Create request body without notes
        RI_IncomingDocumentUploadRequest requestBody = new RI_IncomingDocumentUploadRequest();
        requestBody.parentId = uwSubmission.Id;
        requestBody.documentTypeCode = 'OTH';
        requestBody.documentTypeLabel = 'Other Document';
        requestBody.attachmentType = 'PDF';
        requestBody.attachmentLabel = 'Test Document';
        requestBody.attachmentBlob = 'testBlob';
        requestBody.notes = null;
        requestBody.shareWithAgent = false;

        Test.startTest();
        RI_VDocUploadFileRequest uploadRequest = RI_UnderwritingUploadService.createUnderwritingSubmissionUploadRequest(
            requestBody,
            testUser
        );
        Test.stopTest();

        // Assertions
        System.assertNotEquals(null, uploadRequest, 'Upload request should not be null');
        System.assertEquals('Document Name: Test Document', uploadRequest.notes, 'Default notes should be set');
    }

    /**
     * @description Tests creation of underwriting submission upload request when attachment label is not provided
     * @see RI_UnderwritingUploadService.createUnderwritingSubmissionUploadRequest
     */
    @isTest
    static void testCreateUWSubmissionNoAttachmentLabel() {
        // Get test data
        Underwriting_Submission__c uwSubmission = [
            SELECT Id, Name, Account__c, Account__r.Name, Policy__c, Policy__r.Name
            FROM Underwriting_Submission__c
            LIMIT 1
        ];
        User testUser = [SELECT Id, FirstName, LastName FROM User WHERE FirstName = 'test' LIMIT 1];

        // Create request body without attachment label
        RI_IncomingDocumentUploadRequest requestBody = new RI_IncomingDocumentUploadRequest();
        requestBody.parentId = uwSubmission.Id;
        requestBody.documentTypeCode = 'OTH';
        requestBody.documentTypeLabel = 'Other Document';
        requestBody.attachmentType = 'PDF';
        requestBody.attachmentLabel = null;
        requestBody.attachmentBlob = 'testBlob';
        requestBody.notes = null;
        requestBody.shareWithAgent = false;

        Test.startTest();
        RI_VDocUploadFileRequest uploadRequest = RI_UnderwritingUploadService.createUnderwritingSubmissionUploadRequest(
            requestBody,
            testUser
        );
        Test.stopTest();

        // Assertions
        System.assertNotEquals(null, uploadRequest, 'Upload request should not be null');
        System.assertEquals(
            'Document Name: Untitled Document',
            uploadRequest.notes,
            'Default notes should be set for untitled document'
        );
    }

    /**
     * @description Tests the factory method delegation to RI_UnderwritingUploadService
     * @see RI_CustomObjectUploadFactory.createUnderwritingSubmissionUploadRequest
     */
    @isTest
    static void testCreateUWSubmissionUploadRequest() {
        // Get test data
        Underwriting_Submission__c uwSubmission = [
            SELECT Id, Name, Account__c, Account__r.Name, Policy__c, Policy__r.Name
            FROM Underwriting_Submission__c
            LIMIT 1
        ];
        User testUser = [SELECT Id, FirstName, LastName FROM User WHERE FirstName = 'test' LIMIT 1];

        // Create request body
        RI_IncomingDocumentUploadRequest requestBody = new RI_IncomingDocumentUploadRequest();
        requestBody.parentId = uwSubmission.Id;
        requestBody.documentTypeCode = 'OTH';
        requestBody.documentTypeLabel = 'Other Document';
        requestBody.attachmentType = 'PDF';
        requestBody.attachmentLabel = 'Test Document';
        requestBody.attachmentBlob = 'testBlob';
        requestBody.notes = 'Test notes';
        requestBody.shareWithAgent = true;

        Test.startTest();
        RI_VDocUploadFileRequest uploadRequest = RI_CustomObjectUploadFactory.createUnderwritingSubmissionUploadRequest(
            requestBody,
            testUser
        );
        Test.stopTest();

        // Assertions - This should delegate to RI_UnderwritingUploadService
        System.assertNotEquals(null, uploadRequest, 'Upload request should not be null');
        System.assertEquals(uwSubmission.Account__c, uploadRequest.accountId, 'Account ID should match');
        System.assertEquals(
            uwSubmission.Id,
            uploadRequest.underwritingSubmissionId,
            'Underwriting submission ID should match'
        );
    }

    /**
     * @description Tests the new conditional branch for Underwriting_Submission__c object type in InboundDocumentUploadService
     * @see RI_InboundDocumentUploadService.createUploadRequest
     */
    @isTest
    static void testUWSubmissionTypeUploadRequest() {
        // Get test data
        Underwriting_Submission__c uwSubmission = [
            SELECT Id, Name, Account__c, Account__r.Name, Policy__c, Policy__r.Name
            FROM Underwriting_Submission__c
            LIMIT 1
        ];

        // Create request body
        RI_IncomingDocumentUploadRequest requestBody = new RI_IncomingDocumentUploadRequest();
        requestBody.parentId = uwSubmission.Id;
        requestBody.documentTypeCode = 'OTH';
        requestBody.documentTypeLabel = 'Other Document';
        requestBody.attachmentType = 'PDF';
        requestBody.attachmentLabel = 'Test Document';
        requestBody.attachmentBlob = 'testBlob';
        requestBody.notes = 'Test notes';
        requestBody.shareWithAgent = true;

        Test.startTest();
        RI_VDocUploadFileRequest uploadRequest = RI_InboundDocumentUploadService.createUploadRequest(requestBody);
        Test.stopTest();

        // Assertions - This should use the new factory method for Underwriting_Submission__c
        System.assertNotEquals(null, uploadRequest, 'Upload request should not be null');
        System.assertEquals(uwSubmission.Account__c, uploadRequest.accountId, 'Account ID should match');
        System.assertEquals(
            uwSubmission.Id,
            uploadRequest.underwritingSubmissionId,
            'Underwriting submission ID should match'
        );
        System.assertEquals('Policy', uploadRequest.cabinetId, 'Cabinet ID should match');
    }

    /**
     * @description Tests the new conditional branch with noteId for Underwriting_Submission__c object type
     * @see RI_InboundDocumentUploadService.createUploadRequest
     */
    @isTest
    static void testUWSubmissionTypeWithNoteId() {
        // Get test data
        Underwriting_Submission__c uwSubmission = [
            SELECT Id, Name, Account__c, Account__r.Name, Policy__c, Policy__r.Name
            FROM Underwriting_Submission__c
            LIMIT 1
        ];

        // Create request body with noteId
        RI_IncomingDocumentUploadRequest requestBody = new RI_IncomingDocumentUploadRequest();
        requestBody.parentId = uwSubmission.Id;
        requestBody.documentTypeCode = 'OTH';
        requestBody.documentTypeLabel = 'Other Document';
        requestBody.attachmentType = 'PDF';
        requestBody.attachmentLabel = 'Test Document';
        requestBody.attachmentBlob = 'testBlob';
        requestBody.notes = 'Test notes';
        requestBody.shareWithAgent = false;
        // Get test note ID
        RI_Notes__c testNote = [SELECT Id FROM RI_Notes__c LIMIT 1];
        requestBody.noteId = testNote.Id;

        Test.startTest();
        RI_VDocUploadFileRequest uploadRequest = RI_InboundDocumentUploadService.createUploadRequest(requestBody);
        Test.stopTest();

        // Assertions
        System.assertNotEquals(null, uploadRequest, 'Upload request should not be null');
        System.assertEquals(
            uwSubmission.Id,
            uploadRequest.underwritingSubmissionId,
            'Underwriting submission ID should match'
        );
        System.assertEquals(testNote.Id, uploadRequest.noteId, 'Note ID should be set');
        System.assertEquals(null, uploadRequest.policyId, 'Policy ID should be null when not sharing with agent');
    }

    /**
     * @description Tests that other object types still work as before after adding Underwriting_Submission__c support
     * @see RI_InboundDocumentUploadService.createUploadRequest
     */
    @isTest
    static void testOtherObjectTypes() {
        // Test that other object types still work as before
        Account testAccount = [SELECT Id, Name FROM Account LIMIT 1];

        RI_IncomingDocumentUploadRequest requestBody = new RI_IncomingDocumentUploadRequest();
        requestBody.parentId = testAccount.Id;
        requestBody.documentTypeCode = 'OTH';
        requestBody.documentTypeLabel = 'Other Document';
        requestBody.attachmentType = 'PDF';
        requestBody.attachmentLabel = 'Test Document';
        requestBody.attachmentBlob = 'testBlob';
        requestBody.notes = 'Test notes';

        Test.startTest();
        RI_VDocUploadFileRequest uploadRequest = RI_InboundDocumentUploadService.createUploadRequest(requestBody);
        Test.stopTest();

        // Assertions - Should use existing logic for Account
        System.assertNotEquals(null, uploadRequest, 'Upload request should not be null');
        System.assertEquals(testAccount.Id, uploadRequest.accountId, 'Account ID should match');
        System.assertEquals(testAccount.Name, uploadRequest.accountName, 'Account name should match');
    }

    /**
     * @description Tests edge case with empty request body fields
     * @see RI_UnderwritingUploadService.createUnderwritingSubmissionUploadRequest
     */
    @isTest
    static void testCreateUnderwritingSubmissionWithEmptyFields() {
        // Get test data
        Underwriting_Submission__c uwSubmission = [
            SELECT Id, Name, Account__c, Account__r.Name, Policy__c, Policy__r.Name
            FROM Underwriting_Submission__c
            LIMIT 1
        ];
        User testUser = [SELECT Id, FirstName, LastName FROM User WHERE FirstName = 'test' LIMIT 1];

        // Create request body with empty/null fields
        RI_IncomingDocumentUploadRequest requestBody = new RI_IncomingDocumentUploadRequest();
        requestBody.parentId = uwSubmission.Id;
        requestBody.documentTypeCode = '';
        requestBody.documentTypeLabel = '';
        requestBody.attachmentType = '';
        requestBody.attachmentLabel = '';
        requestBody.attachmentBlob = '';
        requestBody.notes = '';
        requestBody.shareWithAgent = false;

        Test.startTest();
        RI_VDocUploadFileRequest uploadRequest = RI_UnderwritingUploadService.createUnderwritingSubmissionUploadRequest(
            requestBody,
            testUser
        );
        Test.stopTest();

        // Assertions - Should handle empty fields gracefully
        System.assertNotEquals(null, uploadRequest, 'Upload request should not be null');
        System.assertEquals(uwSubmission.Account__c, uploadRequest.accountId, 'Account ID should match');
        System.assertEquals(
            'Document Name: Untitled Document',
            uploadRequest.notes,
            'Default notes should be set for empty attachment label'
        );
    }

    /**
     * @description Tests null request body handling
     * @see RI_UnderwritingUploadService.createUnderwritingSubmissionUploadRequest
     */
    @isTest
    static void testCreateUnderwritingSubmissionWithNullRequestBody() {
        User testUser = [SELECT Id, FirstName, LastName FROM User WHERE FirstName = 'test' LIMIT 1];

        Test.startTest();
        try {
            RI_UnderwritingUploadService.createUnderwritingSubmissionUploadRequest(null, testUser);
            System.assert(false, 'Expected exception was not thrown');
        } catch (Exception e) {
            System.assert(
                e.getMessage().contains('List has no rows') ||
                e.getMessage().contains('Attempt to de-reference a null object'),
                'Expected exception for null request body'
            );
        }
        Test.stopTest();
    }
}
