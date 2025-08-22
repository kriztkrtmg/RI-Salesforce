/**
 * @description       :
 * @author            : Sumee
 * @group             :
 * @last modified on  : 08-22-2025
 * @last modified by  : Sumee
 **/
@IsTest
public class RI_DocumentRequestHandler_TEST {
    @TestSetup
    static void setupTestData() {
        // Create test account
        Account account = RI_TestUtility.createAccount('Personal Account');
        insert account;

        // Create test policy
        VRNA__Policy__c policy = RI_TestUtility.createPolicy(account.Id, null, false);
        policy.VRNA__Department__c = 'Personal';
        policy.VRNA__Policy_Type__c = 'Homeowners';
        insert policy;

        // Create underwriting submission
        Underwriting_Submission__c submission = new Underwriting_Submission__c();
        submission.Policy__c = policy.Id;
        submission.Reason_for_Submitting_to_Underwriter__c = 'Test submission';
        submission.Coverage_and_Limits_Details__c = 'Test coverage and limits';
        insert submission;
    }

    @IsTest
    static void testSaveDocumentRequestSuccess() {
        // Get test data
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        Test.startTest();
        Document_Request__c docRequestRecord = RI_DocumentRequestHandler.saveDocumentRequest(
            'OTH',
            'otherDocuments',
            policy.Id
        );
        Test.stopTest();

        // Assertions
        System.assertNotEquals(null, docRequestRecord, 'Document request should be created.');
        System.assertEquals('OTH', docRequestRecord.Document_Types__c, 'Document type should match.');
        System.assertEquals('otherDocuments', docRequestRecord.Other_Documents__c, 'Other documents should match.');
        System.assertEquals(policy.Id, docRequestRecord.Policy__c, 'Policy should match.');
        System.assertEquals('New', docRequestRecord.Status__c, 'Status should be New.');
        System.assertEquals('ANY', docRequestRecord.Product_Type__c, 'Product type should be ANY.');
    }

    @IsTest
    static void testSaveDocumentRequestWithUnderwritingSubmission() {
        // Get test data
        Underwriting_Submission__c submission = [SELECT Id FROM Underwriting_Submission__c LIMIT 1];

        Test.startTest();
        Document_Request__c docRequestRecord = RI_DocumentRequestHandler.saveDocumentRequest(
            'OTH',
            'otherDocuments',
            submission.Id
        );
        Test.stopTest();

        // Assertions
        System.assertNotEquals(
            null,
            docRequestRecord,
            'Document request should be created from underwriting submission.'
        );
    }

    @IsTest
    static void testSaveDocumentRequestNullInputs() {
        Test.startTest();
        Document_Request__c docRequestRecord = RI_DocumentRequestHandler.saveDocumentRequest(null, null, null);
        Test.stopTest();

        // Assertions
        System.assertEquals(null, docRequestRecord, 'Should return null for null inputs.');
    }

    @IsTest
    static void testSaveDocumentRequestEmptyInputs() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        Test.startTest();
        Document_Request__c docRequestRecord = RI_DocumentRequestHandler.saveDocumentRequest('', '', policy.Id);
        Test.stopTest();

        // Assertions
        System.assertEquals(null, docRequestRecord, 'Should return null for empty inputs.');
    }

    @IsTest
    static void testGetPolicyIdFromUnderwritingSubmissionSuccess() {
        // Get test data
        Underwriting_Submission__c submission = [SELECT Id, Policy__c FROM Underwriting_Submission__c LIMIT 1];

        Test.startTest();
        Id policyId = RI_DocumentRequestHandler.getPolicyIdFromUnderwritingSubmission(submission.Id);
        Test.stopTest();

        // Assertions
        System.assertEquals(submission.Policy__c, policyId, 'Should return correct policy ID.');
    }

    @IsTest
    static void testGetPolicyIdFromUnderwritingSubmissionWithPolicyId() {
        // Get test data
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        Test.startTest();
        Id policyId = RI_DocumentRequestHandler.getPolicyIdFromUnderwritingSubmission(policy.Id);
        Test.stopTest();

        // Assertions
        System.assertEquals(null, policyId, 'Should return null for policy ID input.');
    }

    @IsTest
    static void testGetPolicyIdFromUnderwritingSubmissionNullInput() {
        Test.startTest();
        Id policyId = RI_DocumentRequestHandler.getPolicyIdFromUnderwritingSubmission(null);
        Test.stopTest();

        // Assertions
        System.assertEquals(null, policyId, 'Should return null for null input.');
    }

    @IsTest
    static void testGetPolicyDataForDocumentRequestSuccess() {
        // Get test data
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        Test.startTest();
        Map<String, String> result = RI_DocumentRequestHandler.getPolicyDataForDocumentRequest(policy.Id);
        Test.stopTest();

        // Assertions
        System.assertNotEquals(null, result, 'Should return policy data map.');
        System.assert(result.containsKey('policyType'), 'Should contain policy type.');
        System.assert(result.containsKey('departmentType'), 'Should contain department type.');
    }

    @IsTest
    static void testGetPolicyDataForDocumentRequestNullInput() {
        Test.startTest();
        Map<String, String> result = RI_DocumentRequestHandler.getPolicyDataForDocumentRequest(null);
        Test.stopTest();

        // Assertions
        System.assertNotEquals(null, result, 'Should return empty map for null input.');
        System.assertEquals(0, result.size(), 'Should return empty map for null input.');
    }

    // Test RI_DocumentRequestHelper methods
    @IsTest
    static void testDocumentRequestHelperValidatePermissions() {
        Test.startTest();
        Boolean hasPermissions = RI_DocumentRequestHelper.validatePermissions();
        Test.stopTest();

        // Assertions
        System.assertNotEquals(null, hasPermissions, 'Should return boolean value.');
    }

    @IsTest
    static void testDocumentRequestHelperValidateInputs() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        Test.startTest();

        // Test valid inputs
        Boolean validResult = RI_DocumentRequestHelper.validateInputs('OTH', 'otherDocs', policy.Id);
        System.assertEquals(true, validResult, 'Should return true for valid inputs.');

        // Test invalid inputs - null recordId
        Boolean invalidResult1 = RI_DocumentRequestHelper.validateInputs('OTH', 'otherDocs', null);
        System.assertEquals(false, invalidResult1, 'Should return false for null recordId.');

        // Test invalid inputs - null documentTypes and otherDocuments
        Boolean invalidResult2 = RI_DocumentRequestHelper.validateInputs(null, null, policy.Id);
        System.assertEquals(false, invalidResult2, 'Should return false for null documentTypes and otherDocuments.');

        // Test valid inputs - only documentTypes
        Boolean validResult3 = RI_DocumentRequestHelper.validateInputs('OTH', '', policy.Id);
        System.assertEquals(true, validResult3, 'Should return true when only documentTypes is provided.');

        // Test valid inputs - only otherDocuments
        Boolean validResult4 = RI_DocumentRequestHelper.validateInputs('', 'otherDocs', policy.Id);
        System.assertEquals(true, validResult4, 'Should return true when only otherDocuments is provided.');

        Test.stopTest();
    }

    @IsTest
    static void testDocumentRequestHelperIsUnderwritingSubmission() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];
        Underwriting_Submission__c submission = [SELECT Id FROM Underwriting_Submission__c LIMIT 1];

        Test.startTest();

        // Test with policy ID
        Boolean isPolicy = RI_DocumentRequestHelper.isUnderwritingSubmission(policy.Id);
        System.assertEquals(false, isPolicy, 'Should return false for policy ID.');

        // Test with submission ID
        Boolean isSubmission = RI_DocumentRequestHelper.isUnderwritingSubmission(submission.Id);
        System.assertEquals(true, isSubmission, 'Should return true for submission ID.');

        // Test with null
        Boolean isNull = RI_DocumentRequestHelper.isUnderwritingSubmission(null);
        System.assertEquals(false, isNull, 'Should return false for null input.');

        Test.stopTest();
    }

    @IsTest
    static void testDocumentRequestHelperGetPolicyData() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        Test.startTest();
        VRNA__Policy__c result = RI_DocumentRequestHelper.getPolicyData(policy.Id);
        Test.stopTest();

        // Assertions
        System.assertNotEquals(null, result, 'Should return policy data.');
        System.assertEquals(policy.Id, result.Id, 'Should return correct policy.');
    }

    @IsTest
    static void testDocumentRequestHelperGetPolicyDataForDocumentRequest() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        Test.startTest();
        Map<String, String> result = RI_DocumentRequestHelper.getPolicyDataForDocumentRequest(policy.Id);
        Test.stopTest();

        // Assertions
        System.assertNotEquals(null, result, 'Should return policy data map.');
        System.assert(result.containsKey('policyType'), 'Should contain policy type.');
        System.assert(result.containsKey('departmentType'), 'Should contain department type.');
    }

    @IsTest
    static void testDocumentRequestHelperCreateDocumentRequest() {
        VRNA__Policy__c policy = [SELECT Id, VRNA__Department__c, VRNA__Policy_Type__c FROM VRNA__Policy__c LIMIT 1];

        Test.startTest();
        Document_Request__c docRequest = RI_DocumentRequestHelper.createDocumentRequest('OTH', 'otherDocs', policy);
        Test.stopTest();

        // Assertions
        System.assertNotEquals(null, docRequest, 'Should create document request.');
        System.assertEquals('OTH', docRequest.Document_Types__c, 'Document type should match.');
        System.assertEquals('otherDocs', docRequest.Other_Documents__c, 'Other documents should match.');
        System.assertEquals(policy.Id, docRequest.Policy__c, 'Policy should match.');
        System.assertEquals(policy.VRNA__Department__c, docRequest.Type__c, 'Type should match department.');
        System.assertEquals('ANY', docRequest.Product_Type__c, 'Product type should be ANY.');
        System.assertEquals('New', docRequest.Status__c, 'Status should be New.');
        System.assertEquals(policy.VRNA__Policy_Type__c, docRequest.Policy_Type__c, 'Policy type should match.');
    }

    @IsTest
    static void testSaveDocumentRequestWithOnlyDocumentTypes() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        Test.startTest();
        Document_Request__c docRequestRecord = RI_DocumentRequestHandler.saveDocumentRequest('OTH', null, policy.Id);
        Test.stopTest();

        // Assertions
        System.assertNotEquals(null, docRequestRecord, 'Document request should be created with only document types.');
        System.assertEquals('OTH', docRequestRecord.Document_Types__c, 'Document type should match.');
    }

    @IsTest
    static void testSaveDocumentRequestWithOnlyOtherDocuments() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        Test.startTest();
        Document_Request__c docRequestRecord = RI_DocumentRequestHandler.saveDocumentRequest(
            null,
            'otherDocuments',
            policy.Id
        );
        Test.stopTest();

        // Assertions
        System.assertNotEquals(null, docRequestRecord, 'Document request should be created with only other documents.');
        System.assertEquals('otherDocuments', docRequestRecord.Other_Documents__c, 'Other documents should match.');
    }
}
