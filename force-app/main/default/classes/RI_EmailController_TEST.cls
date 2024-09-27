@IsTest
public class RI_EmailController_TEST {

    @TestSetup
    public static void setupTestData() {
        // Create Folder
        Folder folder = [SELECT Id FROM Folder WHERE DeveloperName = 'Salesforce_Automation_Templates' LIMIT 1];

        // Create EmailTemplate
        EmailTemplate template = [SELECT Id FROM EmailTemplate WHERE FolderId = :folder.Id LIMIT 1];

        // Create Test Account
        Account acc = RI_TestUtility.createAccount('Test Account');
        insert acc;

    }

    @IsTest
    public static void testGetEmailTemplateFolders() {
        Test.startTest();
        List<Folder> folders = RI_EmailController.getEmailTemplateFolders();
        Test.stopTest();
        
        System.assertNotEquals(0, folders.size(), 'At least one folder should be returned');
    }

    @IsTest
    public static void testGetEmailTemplates() {
        Account acc = [SELECT Id FROM Account WHERE Name = 'Test Account' LIMIT 1];
        Folder folder = [SELECT Id FROM Folder WHERE DeveloperName = 'Salesforce_Automation_Templates' LIMIT 1];

        Test.startTest();
        List<EmailTemplate> templates = RI_EmailController.getEmailTemplates(acc.Id, folder.Id);
        Test.stopTest();

        System.assertNotEquals(0, templates.size(), 'At least one email template should be returned');
    }

    @IsTest
    public static void testGetEmailTemplateAlert() {
        Account acc = [SELECT Id FROM Account WHERE Name = 'Test Account' LIMIT 1];
        EmailTemplate template = [SELECT Id FROM EmailTemplate WHERE DeveloperName = 'Agent_Notification_on_Incomplete_IBLF' LIMIT 1];

        Test.startTest();
        String alert = RI_EmailController.getEmailTemplateAlert(acc.Id, template.Id);
        Test.stopTest();

        System.assertEquals(null, alert, 'No alert should be returned if the template matches the record type');
    }

    @IsTest
    public static void testGetCurrentUserEmail() {
        Test.startTest();
        String email = RI_EmailController.getCurrentUserEmail();
        Test.stopTest();

        System.assertNotEquals(null, email, 'User email should not be null');
    }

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

    @IsTest
    public static void testGetContactsForRecord() {
        Account acc = [SELECT Id FROM Account LIMIT 1];

        Test.startTest();
        List<Contact> contacts = RI_EmailController.getContactsForRecord(acc.Id);
        Test.stopTest();

        System.assertEquals(1, contacts.size(), 'One contact should be returned');
    }

    @IsTest
    public static void testGetEmailTemplateContent() {
        Account acc = [SELECT Id FROM Account WHERE Name = 'Test Account' LIMIT 1];
        Contact contact = [SELECT Id FROM Contact WHERE AccountId = :acc.Id LIMIT 1];
        EmailTemplate template = [SELECT Id FROM EmailTemplate WHERE DeveloperName = 'Agent_Notification_on_Incomplete_IBLF' LIMIT 1];

        Test.startTest();
        String content = RI_EmailController.getEmailTemplateContent(template.Id, acc.Id, contact.Id);
        Test.stopTest();

        System.assertNotEquals(null, content, 'Email template content should not be null');
    }

    @IsTest
    public static void testRemoveFile() {
        ContentVersion contentVersion = new ContentVersion(
            Title = 'Test File',
            VersionData = Blob.valueOf('Sample Data'),
            PathOnClient = 'TestFile.txt'
        );
        insert contentVersion;

        Test.startTest();
        RI_EmailController.removeFile(new List<String>{contentVersion.Id});
        Test.stopTest();

        List<ContentDocument> docs = [SELECT Id FROM ContentDocument WHERE Id IN (SELECT ContentDocumentId FROM ContentVersion WHERE Id = :contentVersion.Id)];
        System.assertEquals(0, docs.size(), 'The content document should be deleted');
    }

}
