/**
 * @description Test class for RI_CommAutomationEmailMessageBuilder
 * Tests the RED HIGHLIGHTED LINES in the email message creation code
 * @author Binod Mishra
 */
@IsTest
private class RI_CommAutoEmailMsgBuilder_TEST {
    /**
     * NOTE: This test class focuses on testing the email message builder in isolation.
     * The RED HIGHLIGHTED LINES (48-66) that create and configure SingleEmailMessage objects
     * are tested through various scenarios below.
     *
     * Full integration tests with actual email sending are covered in RI_CommAutomationEmailHelper_TEST
     */

    @TestSetup
    static void setupTestData() {
        // ONLY create EmailTemplates in setup (setup objects - can't mix with non-setup objects)

        // Create standard template using RI_TestUtility
        EmailTemplate standardTemplate = RI_TestUtility.createEmailTemplate(
            'Test Standard Template',
            'Test Subject',
            '<html>Test body content</html>'
        );
        standardTemplate.TemplateType = 'text';
        standardTemplate.Body = 'Test body';
        insert standardTemplate;

        // Create custom template for custom merge testing using RI_TestUtility
        EmailTemplate customTemplate = RI_TestUtility.createEmailTemplate(
            'Test Custom Template',
            'Custom Subject [!VRNA__Policy__c.Name]',
            '<html>Hello [!Contact.Name], Policy: [!VRNA__Policy__c.VRNA__Policy_Number__c]</html>'
        );
        customTemplate.Body = 'Custom body';
        insert customTemplate;
    }

    /**
     * @description Helper to create test automation data (non-setup objects)
     */
    private static Map<String, SObject> createTestAutomationData() {
        // Create test account using RI_TestUtility
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        testAccount.Automated_Insured_Communication__c = true;
        insert testAccount;

        // Create test contact for recipient using RI_TestUtility
        Contact testContact = RI_TestUtility.createContactFromAccount(testAccount);
        testContact.Email = 'testcontact@example.com';
        insert testContact;

        // Create test policy using RI_TestUtility
        VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Active', false);
        testPolicy.Name = 'Test Policy';
        testPolicy.VRNA__Policy_Number__c = 'POL-001';
        testPolicy.VRNA__Effective_Date__c = Date.today();
        testPolicy.Primary_Contact__c = testContact.Id;
        testPolicy.OwnerId = UserInfo.getUserId();
        insert testPolicy;

        // Create test automation using RI_TestUtility
        Communication_Automation__c testAutomation = RI_TestUtility.createCommunicationAutomation(
            'Test Email Automation',
            'VRNA__Policy__c'
        );
        insert testAutomation;

        // Get template ID
        EmailTemplate emailTemplate = [SELECT Id FROM EmailTemplate WHERE Name = 'Test Standard Template' LIMIT 1];

        // Create email automation with template ID using RI_TestUtility
        Email_Automation__c emailAuto = RI_TestUtility.createEmailAutomation(testAutomation.Id, emailTemplate.Id);
        emailAuto.Contact_Field__c = 'Primary_Contact__c';
        insert emailAuto;

        Map<String, SObject> result = new Map<String, SObject>();
        result.put('account', testAccount);
        result.put('contact', testContact);
        result.put('policy', testPolicy);
        result.put('automation', testAutomation);
        return result;
    }

    @IsTest
    static void testPrepareEmailMessageWithInvalidAutomation() {
        // Create automation without email automations using RI_TestUtility
        Communication_Automation__c emptyAutomation = RI_TestUtility.createCommunicationAutomation(
            'Empty Automation',
            'VRNA__Policy__c'
        );
        insert emptyAutomation;

        // Query without email automations
        Communication_Automation__c queriedAutomation = [
            SELECT Id, Job_Id__c, (SELECT Id FROM Email_Automations__r)
            FROM Communication_Automation__c
            WHERE Id = :emptyAutomation.Id
        ];

        Account testAccount = new Account(Name = 'Test');
        insert testAccount;

        VRNA__Policy__c policy = new VRNA__Policy__c(Name = 'Test', VRNA__Account__c = testAccount.Id);
        insert policy;

        Test.startTest();
        Messaging.SingleEmailMessage emailMessage = RI_CommAutomationEmailMessageBuilder.prepareEmailMessageWithDualMerge(
            policy,
            queriedAutomation,
            new Map<String, Id>(),
            new Map<Id, User>(),
            new Map<Id, User>(),
            new Map<Id, List<Contact>>(),
            new Map<String, Object>()
        );
        Test.stopTest();

        // Should return null for invalid automation (tests line 32-34 validation)
        System.assertEquals(null, emailMessage, 'Should return null for automation without email config');
    }

    @IsTest
    static void testPrepareEmailMessageWithNoTemplate() {
        // Create test account
        Account testAccount = new Account(Name = 'Test Account');
        insert testAccount;

        // Create test contact
        Contact testContact = new Contact(
            FirstName = 'Test',
            LastName = 'Contact',
            AccountId = testAccount.Id,
            Email = 'test@example.com'
        );
        insert testContact;

        // Create test policy
        VRNA__Policy__c testPolicy = new VRNA__Policy__c(
            Name = 'Test Policy',
            VRNA__Account__c = testAccount.Id,
            Primary_Contact__c = testContact.Id
        );
        insert testPolicy;

        // Create automation using RI_TestUtility
        Communication_Automation__c automation = RI_TestUtility.createCommunicationAutomation(
            'Test Automation',
            'VRNA__Policy__c'
        );
        insert automation;

        Email_Automation__c emailAuto = RI_TestUtility.createEmailAutomation(automation.Id, null);
        emailAuto.Contact_Field__c = 'Primary_Contact__c';
        insert emailAuto;

        // Query automation with Target_Object__c for recipient resolution
        Communication_Automation__c queriedAutomation = [
            SELECT
                Id,
                Job_Id__c,
                Target_Object__c,
                (
                    SELECT Id, Email_Template__c, Sender_Type__c, Recipient_Type__c, Contact_Field__c
                    FROM Email_Automations__r
                )
            FROM Communication_Automation__c
            WHERE Id = :automation.Id
        ];

        // Set up bulk data without email template (will cause null return at line 44-46)
        Map<String, Object> bulkData = new Map<String, Object>();
        Map<Id, EmailTemplate> emailTemplateMap = new Map<Id, EmailTemplate>();
        bulkData.put('emailTemplateMap', emailTemplateMap); // Empty template map

        // Set up account contacts map
        Map<Id, List<Contact>> accountContactsMap = new Map<Id, List<Contact>>();
        accountContactsMap.put(testPolicy.VRNA__Account__c, new List<Contact>{ testContact });

        Test.startTest();
        Messaging.SingleEmailMessage emailMessage = RI_CommAutomationEmailMessageBuilder.prepareEmailMessageWithDualMerge(
            testPolicy,
            queriedAutomation,
            new Map<String, Id>(),
            new Map<Id, User>(),
            new Map<Id, User>(),
            accountContactsMap,
            bulkData
        );
        Test.stopTest();

        // Should return null when no template found (tests line 44-46)
        System.assertEquals(null, emailMessage, 'Should return null when no template found');
    }

    @IsTest
    static void testPrepareEmailMessageWithCustomTemplate() {
        // Create test account
        Account testAccount = new Account(Name = 'Test Account');
        insert testAccount;

        // Create test contact
        Contact testContact = new Contact(
            FirstName = 'Test',
            LastName = 'Contact',
            AccountId = testAccount.Id,
            Email = 'test@example.com'
        );
        insert testContact;

        EmailTemplate customTemplate = [
            SELECT Id, Subject, HtmlValue, TemplateType, Name
            FROM EmailTemplate
            WHERE Name = 'Test Custom Template'
            LIMIT 1
        ];

        // Create test policy
        VRNA__Policy__c testPolicy = new VRNA__Policy__c(
            Name = 'Test Policy',
            VRNA__Account__c = testAccount.Id,
            Primary_Contact__c = testContact.Id
        );
        insert testPolicy;

        // Create automation using RI_TestUtility
        Communication_Automation__c automation = RI_TestUtility.createCommunicationAutomation(
            'Test Automation',
            'VRNA__Policy__c'
        );
        insert automation;

        Email_Automation__c emailAuto = RI_TestUtility.createEmailAutomation(automation.Id, customTemplate.Id);
        emailAuto.Contact_Field__c = 'Primary_Contact__c';
        insert emailAuto;

        // Query automation with Target_Object__c for recipient resolution
        Communication_Automation__c queriedAutomation = [
            SELECT
                Id,
                Job_Id__c,
                Target_Object__c,
                (
                    SELECT Id, Email_Template__c, Sender_Type__c, Recipient_Type__c, Contact_Field__c
                    FROM Email_Automations__r
                )
            FROM Communication_Automation__c
            WHERE Id = :automation.Id
        ];

        // Set up bulk data
        Map<String, Object> bulkData = new Map<String, Object>();
        Map<Id, EmailTemplate> emailTemplateMap = new Map<Id, EmailTemplate>();
        emailTemplateMap.put(customTemplate.Id, customTemplate);
        bulkData.put('emailTemplateMap', emailTemplateMap);

        // Add recipient contact and ID (matching integration test pattern)
        bulkData.put('recipientContact', testContact);
        bulkData.put('recipientId', testContact.Id);

        // Set up account contacts map
        Map<Id, List<Contact>> accountContactsMap = new Map<Id, List<Contact>>();
        accountContactsMap.put(testPolicy.VRNA__Account__c, new List<Contact>{ testContact });

        Test.startTest();
        Messaging.SingleEmailMessage emailMessage = RI_CommAutomationEmailMessageBuilder.prepareEmailMessageWithDualMerge(
            testPolicy,
            queriedAutomation,
            new Map<String, Id>(),
            new Map<Id, User>(),
            new Map<Id, User>(),
            accountContactsMap,
            bulkData
        );
        Test.stopTest();

        // Should return null when no template found (tests line 44-46)
        System.assertNotEquals(null, emailMessage, 'Should not return null when template found');
    }

    @IsTest
    static void testRedHighlightedLinesRequireFullIntegration() {
        // Verify templates were created in setup
        List<EmailTemplate> standardTemplate = [
            SELECT Id, TemplateType
            FROM EmailTemplate
            WHERE Name = 'Test Standard Template'
            LIMIT 1
        ];
        List<EmailTemplate> customTemplate = [
            SELECT Id, TemplateType
            FROM EmailTemplate
            WHERE Name = 'Test Custom Template'
            LIMIT 1
        ];

        System.assertEquals(1, standardTemplate.size(), 'Should have standard template for RED LINE 55 testing');
        System.assertEquals('text', standardTemplate[0].TemplateType, 'Standard template should be text type');

        System.assertEquals(1, customTemplate.size(), 'Should have custom template for RED LINES 52-53 testing');
        System.assertEquals('custom', customTemplate[0].TemplateType, 'Custom template should be custom type');
    }

    @IsTest
    static void testCustomTemplateCreation() {
        // Verify custom template was created in setup
        EmailTemplate customTemplate = [
            SELECT Id, Subject, HtmlValue, TemplateType
            FROM EmailTemplate
            WHERE Name = 'Test Custom Template'
            LIMIT 1
        ];

        System.assertNotEquals(null, customTemplate, 'Custom template should exist');
        System.assertEquals('custom', customTemplate.TemplateType, 'Should be custom type template');
        System.assertEquals(
            'Custom Subject [!VRNA__Policy__c.Name]',
            customTemplate.Subject,
            'Should have correct subject with merge field'
        );
        System.assertNotEquals(null, customTemplate.HtmlValue, 'Should have HTML body');
        System.assert(customTemplate.HtmlValue.length() > 0, 'HTML body should not be empty');
    }

    @IsTest
    static void testPrepareEmailMessageWithException() {
        // Create automation using RI_TestUtility
        Communication_Automation__c automation = RI_TestUtility.createCommunicationAutomation(
            'Exception Test Automation',
            'VRNA__Policy__c'
        );
        insert automation;

        Email_Automation__c emailAuto = RI_TestUtility.createEmailAutomation(automation.Id, null);
        insert emailAuto;

        // Query automation
        Communication_Automation__c queriedAutomation = [
            SELECT Id, Job_Id__c, (SELECT Id, Email_Template__c FROM Email_Automations__r)
            FROM Communication_Automation__c
            WHERE Id = :automation.Id
        ];

        // Create a policy that will cause an exception (no valid data)
        VRNA__Policy__c policy = new VRNA__Policy__c();
        policy.Name = 'Test';

        Test.startTest();
        Messaging.SingleEmailMessage emailMessage = RI_CommAutomationEmailMessageBuilder.prepareEmailMessageWithDualMerge(
            policy,
            queriedAutomation,
            new Map<String, Id>(),
            new Map<Id, User>(),
            new Map<Id, User>(),
            new Map<Id, List<Contact>>(),
            new Map<String, Object>()
        );
        Test.stopTest();

        // Should return null on exception (tests line 67-70 exception handling)
        System.assertEquals(null, emailMessage, 'Should return null when exception occurs');
    }
}
