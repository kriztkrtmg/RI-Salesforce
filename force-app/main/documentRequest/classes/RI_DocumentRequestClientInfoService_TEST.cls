/**
 * @description Test class for RI_DocumentRequestClientInfoService
 * @author Sumee
 * @date 2025-09-04
 */
@IsTest
public with sharing class RI_DocumentRequestClientInfoService_TEST {
    @TestSetup
    static void setupTestData() {
        // Create test account
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;

        // Create test contact
        Contact testContact = RI_TestUtility.createContactFromAccount(testAccount);
        insert testContact;

        // Create test user
        Profile testProfile = [SELECT Id FROM Profile WHERE Name = 'RNG Producer' LIMIT 1];
        User testUser = RI_TestUtility.createUser('Test', 'User', testProfile.Id, false);
        String uniqueId = String.valueOf(System.currentTimeMillis()) + String.valueOf(Math.random()).substring(2, 8);
        testUser.Username = 'testuser' + uniqueId + '@example.com';
        testUser.Email = 'testuser' + uniqueId + '@example.com';
        testUser.IsActive = true;
        insert testUser;

        // Create test policy
        VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, null, false);
        insert testPolicy;

        // Create test underwriting submission using underwriting test utility
        Underwriting_Submission__c testSubmission = RI_UnderwritingTestUtility.createUnderwritingSubmission(
            testPolicy.Id,
            'clientrep@example.com',
            '555-1234',
            testUser.Id
        );
        insert testSubmission;
    }

    @IsTest
    static void testGetClientRepresentativeInfoWithSubmittedUser() {
        // Get test data
        Underwriting_Submission__c submission = [SELECT Id FROM Underwriting_Submission__c LIMIT 1];
        User testUser = [SELECT Id, Email, Name FROM User WHERE Email LIKE 'testuser%@example.com' LIMIT 1];

        // Create document request using utility method
        Document_Request__c docRequest = RI_TestUtility.createDocumentRequest();
        docRequest.Created_From_Underwriting_Submission__c = true;
        docRequest.Underwriting_Submission__c = submission.Id;
        docRequest.Policy__c = [SELECT Id FROM VRNA__Policy__c LIMIT 1].Id;

        Test.startTest();
        Map<String, String> result = RI_DocumentRequestClientInfoService.getClientRepresentativeInfo(docRequest);
        Test.stopTest();

        // Assertions
        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(testUser.Email, result.get('email'), 'Email should match submitted user email');
        System.assertEquals('555-1234', result.get('phoneNumber'), 'Phone should match submission phone');
        System.assertNotEquals(null, result.get('firstName'), 'First name should be set');
        System.assertNotEquals(null, result.get('lastName'), 'Last name should be set');
    }

    @IsTest
    static void testGetClientRepresentativeInfoWithDirectEmail() {
        // Create a new submission with only direct email (no submitted user)
        VRNA__Policy__c testPolicy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        // Create underwriting submission with direct email (no submitted user) using underwriting test utility
        Underwriting_Submission__c directEmailSubmission = RI_UnderwritingTestUtility.createUnderwritingSubmission(
            testPolicy.Id,
            'directemail@example.com',
            '555-5678',
            null
        );
        insert directEmailSubmission;

        // Create document request
        Document_Request__c docRequest = RI_TestUtility.createDocumentRequest();
        docRequest.Created_From_Underwriting_Submission__c = true;
        docRequest.Underwriting_Submission__c = directEmailSubmission.Id;
        docRequest.Policy__c = testPolicy.Id;

        Test.startTest();
        Map<String, String> result = RI_DocumentRequestClientInfoService.getClientRepresentativeInfo(docRequest);
        Test.stopTest();

        // Assertions
        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals('directemail@example.com', result.get('email'), 'Email should match direct email');
        System.assertEquals('Client', result.get('firstName'), 'First name should be default');
        System.assertEquals('Representative', result.get('lastName'), 'Last name should be default');
        System.assertEquals('555-5678', result.get('phoneNumber'), 'Phone should match submission phone');
    }

    @IsTest
    static void testGetClientRepresentativeInfoNotUnderwritingSubmission() {
        // Create document request that is not from underwriting submission
        Document_Request__c docRequest = new Document_Request__c(
            Created_From_Underwriting_Submission__c = false,
            Policy__c = [SELECT Id FROM VRNA__Policy__c LIMIT 1]
            .Id
        );

        Test.startTest();
        Map<String, String> result = RI_DocumentRequestClientInfoService.getClientRepresentativeInfo(docRequest);
        Test.stopTest();

        // Assertions
        System.assertEquals(null, result, 'Result should be null for non-UW submission');
    }

    @IsTest
    static void testGetClientRepresentativeInfoNoUnderwritingSubmissionId() {
        // Create document request with no underwriting submission ID
        Document_Request__c docRequest = new Document_Request__c(
            Created_From_Underwriting_Submission__c = true,
            Underwriting_Submission__c = null,
            Policy__c = [SELECT Id FROM VRNA__Policy__c LIMIT 1]
            .Id
        );

        Test.startTest();
        Map<String, String> result = RI_DocumentRequestClientInfoService.getClientRepresentativeInfo(docRequest);
        Test.stopTest();

        // Assertions
        System.assertEquals(null, result, 'Result should be null when no UW submission ID');
    }

    @IsTest
    static void testGetClientRepresentativeInfoInvalidSubmissionId() {
        // Test with a non-existent but valid ID by using a different approach
        // Create a real submission first, then delete it to get a valid but non-existent ID
        VRNA__Policy__c testPolicy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        // Create temporary underwriting submission using underwriting test utility
        Underwriting_Submission__c tempSubmission = RI_UnderwritingTestUtility.createUnderwritingSubmission(
            testPolicy.Id,
            'temp@example.com',
            null,
            null
        );
        insert tempSubmission;
        Id tempId = tempSubmission.Id;
        delete tempSubmission;

        // Now use the deleted ID which is valid format but doesn't exist
        Document_Request__c docRequest = new Document_Request__c(
            Created_From_Underwriting_Submission__c = true,
            Underwriting_Submission__c = tempId,
            Policy__c = testPolicy.Id
        );

        Test.startTest();
        Map<String, String> result = RI_DocumentRequestClientInfoService.getClientRepresentativeInfo(docRequest);
        Test.stopTest();

        // Assertions
        System.assertEquals(null, result, 'Result should be null for non-existent submission ID');
    }

    @IsTest
    static void testGetClientRepresentativeInfoNoEmailInfo() {
        // Create a new submission with no email info
        VRNA__Policy__c testPolicy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        // Create underwriting submission with no email using underwriting test utility
        Underwriting_Submission__c noEmailSubmission = RI_UnderwritingTestUtility.createUnderwritingSubmission(
            testPolicy.Id,
            null,
            '555-9999',
            null
        );
        insert noEmailSubmission;

        // Create document request
        Document_Request__c docRequest = RI_TestUtility.createDocumentRequest();
        docRequest.Created_From_Underwriting_Submission__c = true;
        docRequest.Underwriting_Submission__c = noEmailSubmission.Id;
        docRequest.Policy__c = testPolicy.Id;

        Test.startTest();
        Map<String, String> result = RI_DocumentRequestClientInfoService.getClientRepresentativeInfo(docRequest);
        Test.stopTest();

        // Assertions
        System.assertEquals(null, result, 'Result should be null when no email info available');
    }
}
