/**
 * @description       : Test class for RI_EmailService.
 * @author            : Arijeet
 * @group             : Email Management
 * @last modified on  : 06-23-2025
 * @last modified by  : Arijeet
**/
@IsTest
private class RI_EmailService_TEST {

    /**
     * @description Test data setup method. Creates test users, accounts, policies, and contacts.
     */
    @TestSetup
    static void setupTestData() {
        User testUser = RI_TestUtility.createAdminUser();

        System.runAs(testUser) {
            // Create test account and policy
            Account testAccount = RI_TestUtility.createAccount('Test Account');
            insert testAccount;

            VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, null, false);
            insert testPolicy;

            // Create test contact
            Contact testContact = RI_TestUtility.createContactFromAccount(testAccount);
            testContact.Email = 'test@example.com';
            insert testContact;
        }
    }

    /**
     * @description Retrieves the test user created during setup.
     * @return User The test user record.
     */
    private static User getTestUser() {
        return [SELECT Id FROM User WHERE Username = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
    }

    /**
     * @description Tests sending basic emails with various configurations.
     */
    @IsTest
    static void testSendEmail() {
        User testUser = getTestUser();
        Contact testContact = [SELECT Id FROM Contact WHERE Email = 'test@example.com' LIMIT 1];
        VRNA__Policy__c testPolicy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        // Create test content document in the test method
        ContentVersion testContentVersion = new ContentVersion(
            Title = 'Test File',
            PathOnClient = 'test.txt',
            VersionData = Blob.valueOf('Test file content'),
            IsMajorVersion = true
        );
        insert testContentVersion;

        // Query for ContentDocument using the same pattern as the working test
        List<ContentDocument> testContentDocuments = [
            SELECT Id
            FROM ContentDocument
            WHERE Id IN (SELECT ContentDocumentId FROM ContentVersion WHERE Id = :testContentVersion.Id)
        ];
        System.assertEquals(1, testContentDocuments.size(), 'ContentDocument should be created');
        ContentDocument testContentDocument = testContentDocuments[0];

        System.runAs(testUser) {
            Test.startTest();

            // Test 1: Basic email without attachments
            RI_EmailService.EmailRequest basicRequest = new RI_EmailService.EmailRequest();
            basicRequest.toAddress = 'recipient@example.com';
            basicRequest.fromAddress = 'sender@example.com';
            basicRequest.bccAddress = 'bcc@example.com';
            basicRequest.ccAddress = 'cc@example.com';
            basicRequest.subject = 'Test Subject';
            basicRequest.body = 'Test Body';
            basicRequest.templateId = null;
            basicRequest.whatId = testPolicy.Id;
            basicRequest.contactId = testContact.Id;
            basicRequest.fileIds = new List<String>();

            RI_EmailService.sendEmail(basicRequest);

            // Test 2: Email with file IDs
            RI_EmailService.EmailRequest fileRequest = new RI_EmailService.EmailRequest();
            fileRequest.toAddress = 'recipient2@example.com';
            fileRequest.fromAddress = 'sender@example.com';
            fileRequest.bccAddress = 'bcc@example.com';
            fileRequest.ccAddress = 'cc@example.com';
            fileRequest.subject = 'File Subject';
            fileRequest.body = 'File Body';
            fileRequest.templateId = null;
            fileRequest.whatId = testPolicy.Id;
            fileRequest.contactId = testContact.Id;
            fileRequest.fileIds = new List<String>{ testContentVersion.Id };

            RI_EmailService.sendEmail(fileRequest);

            Test.stopTest();

            // Verify emails were sent using EmailMessage
            List<EmailMessage> sentEmails = [SELECT Id FROM EmailMessage];
            System.assertEquals(2, sentEmails.size(), 'Two emails should have been sent.');
        }
    }

    /**
     * @description Tests sending emails with file attachments using sendEmailWithFiles method.
     */
    @IsTest
    static void testSendEmailWithFiles() {
        User testUser = getTestUser();
        Contact testContact = [SELECT Id FROM Contact WHERE Email = 'test@example.com' LIMIT 1];
        VRNA__Policy__c testPolicy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        System.runAs(testUser) {
            Test.startTest();

            // Test 1: Email with base64 files and reply-to
            RI_EmailService.EmailRequest filesRequest = new RI_EmailService.EmailRequest();
            filesRequest.toAddress = 'recipient@example.com';
            filesRequest.fromAddress = 'sender@example.com';
            filesRequest.bccAddress = 'bcc@example.com';
            filesRequest.ccAddress = 'cc@example.com';
            filesRequest.subject = 'Files Subject';
            filesRequest.body = 'Files Body';
            filesRequest.templateId = null;
            filesRequest.whatId = testPolicy.Id;
            filesRequest.contactId = testContact.Id;
            filesRequest.replyTo = 'reply@example.com';
            filesRequest.base64Files = new List<Map<String, Object>>();

            RI_EmailService.sendEmailWithFiles(filesRequest);

            // Test 2: Email with null reply-to
            RI_EmailService.EmailRequest nullReplyRequest = new RI_EmailService.EmailRequest();
            nullReplyRequest.toAddress = 'recipient2@example.com';
            nullReplyRequest.fromAddress = 'sender@example.com';
            nullReplyRequest.bccAddress = 'bcc@example.com';
            nullReplyRequest.ccAddress = 'cc@example.com';
            nullReplyRequest.subject = 'Null Reply Subject';
            nullReplyRequest.body = 'Null Reply Body';
            nullReplyRequest.templateId = null;
            nullReplyRequest.whatId = testPolicy.Id;
            nullReplyRequest.contactId = testContact.Id;
            nullReplyRequest.replyTo = null;
            nullReplyRequest.base64Files = new List<Map<String, Object>>();

            RI_EmailService.sendEmailWithFiles(nullReplyRequest);

            Test.stopTest();

            // Verify emails were sent using EmailMessage
            List<EmailMessage> sentEmails = [SELECT Id FROM EmailMessage];
            System.assertEquals(2, sentEmails.size(), 'Two emails should have been sent.');
        }
    }

    /**
     * @description Tests edge cases and error handling.
     */
    @IsTest
    static void testEdgeCases() {
        User testUser = getTestUser();
        Contact testContact = [SELECT Id FROM Contact WHERE Email = 'test@example.com' LIMIT 1];
        VRNA__Policy__c testPolicy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        System.runAs(testUser) {
            Test.startTest();

            // Test with null file IDs
            RI_EmailService.EmailRequest nullFileRequest = new RI_EmailService.EmailRequest();
            nullFileRequest.toAddress = 'recipient@example.com';
            nullFileRequest.fromAddress = 'sender@example.com';
            nullFileRequest.bccAddress = 'bcc@example.com';
            nullFileRequest.ccAddress = 'cc@example.com';
            nullFileRequest.subject = 'Null Files Subject';
            nullFileRequest.body = 'Null Files Body';
            nullFileRequest.templateId = null;
            nullFileRequest.whatId = testPolicy.Id;
            nullFileRequest.contactId = testContact.Id;
            nullFileRequest.fileIds = null;

            RI_EmailService.sendEmail(nullFileRequest);

            // Test with empty file IDs list
            RI_EmailService.EmailRequest emptyFileRequest = new RI_EmailService.EmailRequest();
            emptyFileRequest.toAddress = 'recipient2@example.com';
            emptyFileRequest.fromAddress = 'sender@example.com';
            emptyFileRequest.bccAddress = 'bcc@example.com';
            emptyFileRequest.ccAddress = 'cc@example.com';
            emptyFileRequest.subject = 'Empty Files Subject';
            emptyFileRequest.body = 'Empty Files Body';
            emptyFileRequest.templateId = null;
            emptyFileRequest.whatId = testPolicy.Id;
            emptyFileRequest.contactId = testContact.Id;
            emptyFileRequest.fileIds = new List<String>();

            RI_EmailService.sendEmail(emptyFileRequest);

            Test.stopTest();

            // Verify emails were sent using EmailMessage
            List<EmailMessage> sentEmails = [SELECT Id FROM EmailMessage];
            System.assertEquals(2, sentEmails.size(), 'Two emails should have been sent.');
        }
    }
}