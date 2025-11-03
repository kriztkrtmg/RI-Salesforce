/**
 * @description Test class for RI_EmailTemplateBuilderController
 * @author Binod Mishra
 * @date 2025
 */
@IsTest
public class RI_EmailTemplateBuilderController_TEST {
    @TestSetup
    static void setupTestData() {
        // Create test user with unique username
        String uniqueUsername = 'testuser' + System.now().getTime() + '@test.com.test';
        User testUser = new User(
            FirstName = 'Test',
            LastName = 'User',
            Email = 'testuser@test.com',
            Username = uniqueUsername,
            Alias = 'tuser',
            TimeZoneSidKey = 'America/Los_Angeles',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ProfileId = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1]
            .Id
        );
        insert testUser;
    }

    /**
     * @description Helper method to get a valid folder ID for testing
     * @return Id A valid folder ID
     */
    private static Id getTestFolderId() {
        List<Folder> folders = [
            SELECT Id
            FROM Folder
            WHERE Type = 'Email'
            LIMIT 1
        ];
        return folders.isEmpty() ? null : folders[0].Id;
    }

    @IsTest
    static void testGetMergeFields() {
        Test.startTest();

        List<Map<String, Object>> result = RI_EmailTemplateBuilderController.getMergeFields('User', 'Policy');

        Test.stopTest();

        Assert.isNotNull(result, 'Merge fields should not be null');
        Assert.isTrue(result.size() > 0, 'Should return merge fields');

        // Verify we have fields for different types
        Boolean hasUserFields = false;
        Boolean hasPolicyFields = false;
        Boolean hasSystemFields = false;

        for (Map<String, Object> field : result) {
            String fieldType = (String) field.get('type');
            if (fieldType == 'User') {
                hasUserFields = true;
            }
            if (fieldType == 'VRNA__Policy__c') {
                hasPolicyFields = true;
            }
            if (fieldType == 'System') {
                hasSystemFields = true;
            }
        }

        Assert.isTrue(hasUserFields, 'Should have User fields');
        Assert.isTrue(hasPolicyFields, 'Should have Policy fields');
        Assert.isTrue(hasSystemFields, 'Should have System fields');
    }

    @IsTest
    static void testGetMergeFieldsContactAccount() {
        Test.startTest();

        List<Map<String, Object>> result = RI_EmailTemplateBuilderController.getMergeFields('Contact', 'Account');

        Test.stopTest();

        Assert.isNotNull(result, 'Merge fields should not be null');
        Assert.isTrue(result.size() > 0, 'Should return merge fields');

        // Verify we have Contact and Account fields
        Boolean hasContactFields = false;
        Boolean hasAccountFields = false;

        for (Map<String, Object> field : result) {
            String fieldType = (String) field.get('type');
            if (fieldType == 'Contact') {
                hasContactFields = true;
            }
            if (fieldType == 'Account') {
                hasAccountFields = true;
            }
        }

        Assert.isTrue(hasContactFields, 'Should have Contact fields');
        Assert.isTrue(hasAccountFields, 'Should have Account fields');
    }

    @IsTest
    static void testCreateEmailTemplateSuccess() {
        Test.startTest();

        RI_EmailTemplateBuilderController.EmailTemplateData templateData = new RI_EmailTemplateBuilderController.EmailTemplateData();
        // Make template name unique to avoid conflicts
        templateData.templateName = 'Test Template ' + System.now().getTime();
        templateData.templateDescription = 'Test Description';
        templateData.emailContent = '<p>Test email content</p>';
        templateData.recipientType = 'User';
        templateData.targetObjectType = 'Policy';

        String result = RI_EmailTemplateBuilderController.createEmailTemplate(
            templateData.templateName,
            templateData.templateDescription,
            templateData.emailContent,
            templateData.emailSubject,
            templateData.recipientType,
            templateData.targetObjectType,
            null,
            false
        );

        Test.stopTest();

        Assert.isNotNull(result, 'Template ID should not be null');

        // Verify template was created
        List<EmailTemplate> templates = [
            SELECT Id, Name, Description, Body, IsActive, TemplateType, Subject
            FROM EmailTemplate
            WHERE Id = :result
        ];

        Assert.areEqual(1, templates.size(), 'Template should be created');
        Assert.areEqual(templateData.templateName, templates[0].Name, 'Template name should match');
        Assert.areEqual('Test Description', templates[0].Description, 'Template description should match');
        Assert.areEqual('<p>Test email content</p>', templates[0].Body, 'Template content should match');
    }

    @IsTest
    static void testCreateEmailTemplateValidation() {
        Test.startTest();

        // Test null template name
        try {
            RI_EmailTemplateBuilderController.createEmailTemplate(null, null, null, null, null, null, null, false);
            Assert.fail('Should have thrown exception for null template name');
        } catch (Exception e) {
            Assert.isTrue(
                e.getMessage().contains('Template name is required'),
                'Should validate null template name. Actual message: ' + e.getMessage()
            );
        }

        // Test missing template name
        RI_EmailTemplateBuilderController.EmailTemplateData templateData = new RI_EmailTemplateBuilderController.EmailTemplateData();
        templateData.templateName = '';
        templateData.emailContent = '<p>Test content</p>';

        try {
            RI_EmailTemplateBuilderController.createEmailTemplate(
                templateData.templateName,
                templateData.templateDescription,
                templateData.emailContent,
                templateData.emailSubject,
                templateData.recipientType,
                templateData.targetObjectType,
                null,
                false
            );
            Assert.fail('Should have thrown exception for missing template name');
        } catch (Exception e) {
            Assert.isTrue(
                e.getMessage().contains('Template name is required'),
                'Should validate template name. Actual message: ' + e.getMessage()
            );
        }

        Test.stopTest();
    }

    @IsTest
    static void testCreateEmailTemplateDuplicateName() {
        // Get the Renegade Automation Templates folder
        List<Folder> automationFolders = [
            SELECT Id
            FROM Folder
            WHERE Name = 'Renegade Automation Templates' AND Type = 'Email'
            LIMIT 1
        ];

        // Create first template using RI_TestUtility
        EmailTemplate existingTemplate = RI_TestUtility.createEmailTemplate(
            'Duplicate Test',
            'Test Subject',
            '<p>Existing template</p>'
        );
        existingTemplate.TemplateType = 'text';
        existingTemplate.FolderId = automationFolders[0].Id;
        insert existingTemplate;

        Test.startTest();

        // Try to create duplicate
        RI_EmailTemplateBuilderController.EmailTemplateData templateData = new RI_EmailTemplateBuilderController.EmailTemplateData();
        templateData.templateName = 'Duplicate Test';
        templateData.emailContent = '<p>New template</p>';
        templateData.recipientType = 'User';
        templateData.targetObjectType = 'Policy';

        try {
            RI_EmailTemplateBuilderController.createEmailTemplate(
                templateData.templateName,
                templateData.templateDescription,
                templateData.emailContent,
                templateData.emailSubject,
                templateData.recipientType,
                templateData.targetObjectType,
                null,
                false
            );
            Assert.fail('Should have thrown exception for duplicate name');
        } catch (Exception e) {
            Assert.isTrue(
                e.getMessage().contains('already exists'),
                'Should detect duplicate name. Actual message: ' + e.getMessage()
            );
        }

        Test.stopTest();
    }

    @IsTest
    static void testCreateEmailTemplateWithUserFolder() {
        Test.startTest();

        // Create email template - this should use available folder
        String templateId = RI_EmailTemplateBuilderController.createEmailTemplate(
            'User Folder Test Template',
            'Test Description',
            '<p>Test email content</p>',
            'Test Subject',
            'User',
            'Policy',
            'Prospective',
            false
        );

        Test.stopTest();

        Assert.isNotNull(templateId, 'Template ID should not be null');

        // Verify template was created
        List<EmailTemplate> templates = [
            SELECT Id, Name, FolderId, Folder.Name
            FROM EmailTemplate
            WHERE Id = :templateId
        ];

        Assert.areEqual(1, templates.size(), 'Template should be created');
        Assert.areEqual('User Folder Test Template', templates[0].Name, 'Template name should match');

        // Verify the template is in a folder
        String folderName = templates[0].Folder.Name;
        Assert.isNotNull(folderName, 'Template should be in a folder');

        // Verify the folder exists
        List<Folder> folders = [
            SELECT Id, Name, Type
            FROM Folder
            WHERE Id = :templates[0].FolderId
        ];

        Assert.areEqual(1, folders.size(), 'Folder should exist');
        Assert.areEqual('Email', folders[0].Type, 'Folder should be Email type');
    }
}
