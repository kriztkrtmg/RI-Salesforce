/**
 * @description       : Test class for RI_EmailController
 * @author            : Binod Mishra
 * @group             : Email Management
 * @last modified on  : 06-16-2025
 * @last modified by  : Arijeet
 **/
@IsTest
public class RI_EmailController_TEST {
    /**
     * @description Sets up test data required for all test methods in this class.
     */
    @TestSetup
    public static void setupTestData() {
        // Create EmailTemplate
        EmailTemplate template = [SELECT Id FROM EmailTemplate LIMIT 1];

        // Create Test Account
        Account acc = RI_TestUtility.createAccount('Test Account');
        insert acc;
    }

    /**
     * @description Tests retrieval of email folders using RI_EmailController.getEmailFolders().
     *              Asserts that at least one folder is returned.
     */
    @IsTest
    public static void testGetEmailFolders() {
        Test.startTest();
        List<RI_EmailFolderDto> folders = RI_EmailController.getEmailFolders();
        Test.stopTest();

        System.assertNotEquals(0, folders.size(), 'At least one folder should be returned');
    }

    /**
     * @description Tests retrieval of email templates for a given account and folder.
     *              Asserts that at least one template is returned.
     */
    @IsTest
    public static void testGetEmailTemplates() {
        Account acc = [SELECT Id FROM Account WHERE Name = 'Test Account' LIMIT 1];
        Folder folder = [SELECT Id FROM Folder WHERE DeveloperName = 'Salesforce_Automation_Templates' LIMIT 1];

        Test.startTest();
        List<EmailTemplate> templates = RI_EmailController.getEmailTemplates(acc.Id, folder.Id);
        Test.stopTest();

        System.assertNotEquals(0, templates.size(), 'At least one email template should be returned');
    }

    /**
     * @description Tests retrieval of email template alert for a given account and template.
     *              Asserts that no alert is returned if the template matches the record type.
     */
    @IsTest
    public static void testGetEmailTemplateAlert() {
        Account acc = [SELECT Id FROM Account WHERE Name = 'Test Account' LIMIT 1];
        EmailTemplate template = [
            SELECT Id
            FROM EmailTemplate
            WHERE DeveloperName = 'Agent_Notification_on_Incomplete_IBLF'
            LIMIT 1
        ];

        Test.startTest();
        String alert = RI_EmailController.getEmailTemplateAlert(acc.Id, template.Id);
        Test.stopTest();

        System.assertEquals(null, alert, 'No alert should be returned if the template matches the record type');
    }

    /**
     * @description Tests retrieval of the current user's email address.
     *              Asserts that the returned email is not null.
     */
    @IsTest
    public static void testGetCurrentUserEmail() {
        Test.startTest();
        String email = RI_EmailController.getCurrentUserEmail();
        Test.stopTest();

        System.assertNotEquals(null, email, 'User email should not be null');
    }

    /**
     * @description Tests sending an email using RI_EmailController.sendEmail().
     *              Asserts that one email message is sent.
     */
    @IsTest
    public static void testSendEmail() {
        Account acc = [SELECT Id FROM Account WHERE Name = 'Test Account' LIMIT 1];
        Contact contact = [SELECT Id FROM Contact WHERE AccountId = :acc.Id LIMIT 1];

        Test.startTest();
        RI_EmailController.sendEmail(
            'test@example.com',
            'from@example.com',
            'cc@example.com',
            'bcc@example.com',
            'Test Subject',
            'This is a test body',
            new List<String>{},
            null,
            acc.Id,
            contact.Id
        );
        Test.stopTest();

        List<EmailMessage> sentEmails = [SELECT Id FROM EmailMessage];
        System.assertEquals(1, sentEmails.size(), 'One email should have been sent');
    }

    /**
     * @description Tests retrieval of contacts for a given record using RI_EmailController.getContactsForRecord().
     *              Asserts that one contact is returned.
     */
    @IsTest
    public static void testGetContactsForRecord() {
        Account acc = [SELECT Id FROM Account LIMIT 1];

        Test.startTest();
        List<Contact> contacts = RI_EmailController.getContactsForRecord(acc.Id);
        Test.stopTest();

        System.assertEquals(1, contacts.size(), 'One contact should be returned');
    }

    /**
     * @description Tests retrieval of email template content for a given template, account, and contact.
     *              Asserts that the content is not null.
     */
    @IsTest
    public static void testGetEmailTemplateContent() {
        Account acc = [SELECT Id FROM Account WHERE Name = 'Test Account' LIMIT 1];
        Contact contact = [SELECT Id FROM Contact WHERE AccountId = :acc.Id LIMIT 1];
        EmailTemplate template = [
            SELECT Id
            FROM EmailTemplate
            WHERE DeveloperName = 'Agent_Notification_on_Incomplete_IBLF'
            LIMIT 1
        ];

        Test.startTest();
        String content = RI_EmailController.getEmailTemplateContent(template.Id, acc.Id, contact.Id);
        Test.stopTest();

        System.assertNotEquals(null, content, 'Email template content should not be null');
    }

    /**
     * @description Tests removal of a file using RI_EmailController.removeFile().
     *              Asserts that the content document is deleted.
     */
    @IsTest
    public static void testRemoveFile() {
        ContentVersion contentVersion = new ContentVersion(
            Title = 'Test File',
            VersionData = Blob.valueOf('Sample Data'),
            PathOnClient = 'TestFile.txt'
        );
        insert contentVersion;

        Test.startTest();
        RI_EmailController.removeFile(new List<String>{ contentVersion.Id });
        Test.stopTest();

        List<ContentDocument> docs = [
            SELECT Id
            FROM ContentDocument
            WHERE Id IN (SELECT ContentDocumentId FROM ContentVersion WHERE Id = :contentVersion.Id)
        ];
        System.assertEquals(0, docs.size(), 'The content document should be deleted');
    }

    /**
     * @description Tests retrieval of the most recent emails for a record using RI_EmailController.getRecentEmailsForRecord().
     *              Asserts that only the 5 most recent emails are returned and their fields match the expected values.
     */
    @IsTest
    public static void testGetRecentEmailsForRecord() {
        Account acc = [SELECT Id FROM Account WHERE Name = 'Test Account' LIMIT 1];

        List<EmailMessage> emails = new List<EmailMessage>();
        for (Integer i = 0; i < 10; i++) {
            emails.add(
                new EmailMessage(
                    Subject = 'Test Email ' + i,
                    FromAddress = 'from@example.com',
                    ToAddress = 'to@example.com',
                    CcAddress = 'cc@example.com',
                    BccAddress = 'bcc@example.com',
                    HtmlBody = '<p>Test body</p>',
                    Status = '3',
                    RelatedToId = acc.Id
                )
            );
        }
        insert emails;

        Test.startTest();
        List<EmailMessage> recentEmails = RI_EmailController.getRecentEmailsForRecord(acc.Id);
        Test.stopTest();

        System.assertEquals(5, recentEmails.size(), 'Only the recent 5 emails should be returned');
        System.assertEquals(emails[0].FromAddress, recentEmails[0].FromAddress, 'From addresses should match');
        System.assertEquals(emails[0].ToAddress, recentEmails[0].ToAddress, 'To addresses should match');
        System.assertEquals(emails[0].HtmlBody, recentEmails[0].HtmlBody, 'Html bodies should match');
        System.assertEquals(emails[0].Status, recentEmails[0].Status, 'Statuses should match');
        System.assertEquals(emails[0].CcAddress, recentEmails[0].CcAddress, 'Cc addresses should match');
        System.assertEquals(emails[0].BccAddress, recentEmails[0].BccAddress, 'Bcc addresses should match');
    }

    /**
     * @description mergeTemplate must not wrap full HTML documents in Renegade_Email_Template
     *              (which strips <img> tags and swaps header/footer for the Beaverton banner).
     */
    @IsTest
    public static void testMergeTemplateFullHtmlUnchanged() {
        String fullHtml = '<html><body><img src="https://example.com/logo.png"/><p>Proposal content</p></body></html>';
        Test.startTest();
        String result = RI_EmailControllerHelper.mergeTemplate(fullHtml, 'Subject');
        Test.stopTest();
        System.assertEquals(fullHtml, result, 'Full HTML emails must be sent as-is');
    }
}
