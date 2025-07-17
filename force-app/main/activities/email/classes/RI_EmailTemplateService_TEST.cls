/**
 * @description       : Test class for RI_EmailTemplateService.
 * @author            : Arijeet
 * @group             : Email Management
 * @last modified on  : 07-18-2025
 * @last modified by  : Arijeet
**/
@IsTest
private class RI_EmailTemplateService_TEST {

    /**
     * @description Test data setup method. Creates test users, accounts, policies, contacts,
     *              and email templates to be used by test methods.
     */
    @TestSetup
    static void setupTestData() {
        User testUser = RI_TestUtility.createAdminUser();

        System.runAs(testUser) {
            // Get a proper folder for email templates
            Id folderId;
            try {
                folderId = [SELECT Id FROM Folder WHERE DeveloperName = 'Renegade_Automation_Templates' LIMIT 1].Id;
            } catch (Exception e) {
                // Fallback to user folder if the automation folder doesn't exist
                folderId = UserInfo.getUserId();
            }

            // Create test account and policy
            Account testAccount = RI_TestUtility.createAccount('Test Account');
            insert testAccount;

            VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, null, false);
            insert testPolicy;

            // Create test contact
            Contact testContact = RI_TestUtility.createContactFromAccount(testAccount);
            insert testContact;

            // Create test email templates
            List<EmailTemplate> templatesToInsert = new List<EmailTemplate>();

            // Create text template for Policy
            EmailTemplate policyTemplate = new EmailTemplate(
                Name = 'Policy Template',
                DeveloperName = 'Policy_Template_Service_Test',
                Subject = 'Policy Subject',
                Body = 'Policy Body for {!VRNA__Policy__c.Name}',
                TemplateType = 'text',
                IsActive = true,
                FolderId = folderId
            );
            templatesToInsert.add(policyTemplate);

            // Create custom template for Account
            EmailTemplate accountTemplate = new EmailTemplate(
                Name = 'Account Template',
                DeveloperName = 'Account_Template_Service_Test',
                Subject = 'Account Subject',
                Body = 'Account Body for {!Account.Name}',
                TemplateType = 'custom',
                IsActive = true,
                FolderId = folderId
            );
            templatesToInsert.add(accountTemplate);

            // Create visualforce template for Contact
            EmailTemplate contactTemplate = new EmailTemplate(
                Name = 'Contact Template',
                DeveloperName = 'Contact_Template_Service_Test',
                Subject = 'Contact Subject',
                Markup = '<messaging:emailTemplate subject="Contact Subject" recipientType="Contact"><messaging:plainTextEmailBody>Contact Body for {!Contact.Name}</messaging:plainTextEmailBody></messaging:emailTemplate>',
                TemplateType = 'visualforce',
                IsActive = true,
                FolderId = folderId
            );
            templatesToInsert.add(contactTemplate);

            // Create inactive template (should not be included)
            EmailTemplate inactiveTemplate = new EmailTemplate(
                Name = 'Inactive Template',
                DeveloperName = 'Inactive_Template_Service_Test',
                Subject = 'Inactive Subject',
                Body = 'Inactive Body',
                TemplateType = 'text',
                IsActive = false,
                FolderId = folderId
            );
            templatesToInsert.add(inactiveTemplate);

            insert templatesToInsert;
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
     * @description Tests fetching all available email templates for a policy record without folder selection.
     *              Verifies that only compatible templates are returned from all folders.
     */
    @IsTest
    static void testGetAllAvailableEmailTemplatesForPolicy() {
        User testUser = getTestUser();
        VRNA__Policy__c testPolicy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        System.runAs(testUser) {
            Test.startTest();
            List<EmailTemplate> templates = RI_EmailTemplateService.getAllAvailableEmailTemplates(testPolicy.Id);
            Test.stopTest();

            // Should return at least the policy template
            System.assertNotEquals(0, templates.size(), 'Should return at least one template for policy.');

            // Verify all returned templates are active
            for (EmailTemplate template : templates) {
                System.assertEquals(true, template.IsActive, 'Should only return active templates.');
            }

            // Verify that policy template is included
            Boolean foundPolicyTemplate = false;
            for (EmailTemplate template : templates) {
                if (template.Name == 'Policy Template') {
                    foundPolicyTemplate = true;
                    break;
                }
            }
            System.assertEquals(true, foundPolicyTemplate, 'Should include the policy template.');
        }
    }

    /**
     * @description Tests fetching all available email templates for an account record.
     */
    @IsTest
    static void testGetAllAvailableEmailTemplatesForAccount() {
        User testUser = getTestUser();
        Account testAccount = [SELECT Id FROM Account WHERE Name = 'Test Account' LIMIT 1];

        System.runAs(testUser) {
            Test.startTest();
            List<EmailTemplate> templates = RI_EmailTemplateService.getAllAvailableEmailTemplates(testAccount.Id);
            Test.stopTest();

            // Should return at least the account template
            System.assertNotEquals(0, templates.size(), 'Should return at least one template for account.');

            // Verify that account template is included
            Boolean foundAccountTemplate = false;
            for (EmailTemplate template : templates) {
                if (template.Name == 'Account Template') {
                    foundAccountTemplate = true;
                    break;
                }
            }
            System.assertEquals(true, foundAccountTemplate, 'Should include the account template.');
        }
    }

    /**
     * @description Tests fetching all available email templates for a contact record.
     */
    @IsTest
    static void testGetAllAvailableEmailTemplatesForContact() {
        User testUser = getTestUser();
        Contact testContact = [SELECT Id FROM Contact LIMIT 1];

        System.runAs(testUser) {
            Test.startTest();
            List<EmailTemplate> templates = RI_EmailTemplateService.getAllAvailableEmailTemplates(testContact.Id);
            Test.stopTest();

            // Should return at least the contact template
            System.assertNotEquals(0, templates.size(), 'Should return at least one template for contact.');

            // Verify that contact template is included
            Boolean foundContactTemplate = false;
            for (EmailTemplate template : templates) {
                if (template.Name == 'Contact Template') {
                    foundContactTemplate = true;
                    break;
                }
            }
            System.assertEquals(true, foundContactTemplate, 'Should include the contact template.');
        }
    }

    /**
     * @description Tests fetching email template content.
     */
    @IsTest
    static void testGetEmailTemplateContent() {
        User testUser = getTestUser();
        VRNA__Policy__c testPolicy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];
        Contact testContact = [SELECT Id FROM Contact LIMIT 1];
        EmailTemplate policyTemplate = [SELECT Id FROM EmailTemplate WHERE Name = 'Policy Template' LIMIT 1];

        System.runAs(testUser) {
            Test.startTest();
            String content = RI_EmailTemplateService.getEmailTemplateContent(
                policyTemplate.Id,
                testPolicy.Id,
                testContact.Id
            );
            Test.stopTest();

            // Should return JSON string containing both subject and body
            System.assertNotEquals(null, content, 'Should return template content.');

            // Parse the JSON response
            Map<String, Object> templateContent = (Map<String, Object>) JSON.deserializeUntyped(content);

            // Verify both subject and body are present
            System.assertEquals(2, templateContent.size(), 'JSON should contain exactly 2 keys: subject and body.');
            System.assert(templateContent.containsKey('subject'), 'JSON should contain subject key.');
            System.assert(templateContent.containsKey('body'), 'JSON should contain body key.');

            // Verify content contains expected values
            String subject = (String) templateContent.get('subject');
            String body = (String) templateContent.get('body');

            System.assert(subject.contains('Policy Subject'), 'Subject should contain template subject.');
            System.assert(body.contains('Policy Body'), 'Body should contain template body.');
        }
    }

    /**
     * @description Tests fetching email template content with invalid template ID.
     */
    @IsTest
    static void testGetEmailTemplateContentInvalidTemplate() {
        User testUser = getTestUser();
        VRNA__Policy__c testPolicy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];
        Contact testContact = [SELECT Id FROM Contact LIMIT 1];

        System.runAs(testUser) {
            Test.startTest();
            try {
                RI_EmailTemplateService.getEmailTemplateContent(
                    UserInfo.getUserId(), // Invalid template ID
                    testPolicy.Id,
                    testContact.Id
                );
                System.assert(false, 'Should have thrown an exception for invalid template ID.');
            } catch (AuraHandledException e) {
                // Expected behavior
                System.assert(e.getMessage().contains('Error'), 'Error message should mention error.');
            }
            Test.stopTest();
        }
    }
}