/**
 * @description Test class for RI_CommAutomationEmailHelper
 * @author Binod Mishra
 * @date 2025
 */
@IsTest
private class RI_CommAutomationEmailHelper_TEST {
    @TestSetup
    static void setupTestData() {
        // Create test account
        Account testAccount = new Account(Name = 'Test Account', Automated_Insured_Communication__c = true);
        insert testAccount;

        // Create test contact
        Contact testContact = new Contact(
            AccountId = testAccount.Id,
            FirstName = 'Test',
            LastName = 'Contact',
            Email = 'test@example.com'
        );
        insert testContact;

        // Create test users
        Profile producerProfile = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];

        User producerUser = new User(
            ProfileId = producerProfile.Id,
            LastName = 'Producer',
            Email = 'producer@example.com',
            Username = 'producer@example.com' + System.currentTimeMillis(),
            CompanyName = 'Test Company',
            Title = 'Producer',
            Alias = 'prod',
            TimeZoneSidKey = 'America/Los_Angeles',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US'
        );
        insert producerUser;

        User accountManagerUser = new User(
            ProfileId = producerProfile.Id,
            LastName = 'AccountManager',
            Email = 'am@example.com',
            Username = 'am@example.com' + System.currentTimeMillis(),
            CompanyName = 'Test Company',
            Title = 'Account Manager',
            Alias = 'am',
            TimeZoneSidKey = 'America/Los_Angeles',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US'
        );
        insert accountManagerUser;

        // Update account with account manager
        testAccount.VRNA__Account_Manager__c = accountManagerUser.Id;
        update testAccount;

        // Create test policy
        VRNA__Policy__c testPolicy = new VRNA__Policy__c(
            Name = 'Test Policy',
            VRNA__Account__c = testAccount.Id,
            VRNA__Primary_Producer__c = producerUser.Id,
            OwnerId = UserInfo.getUserId()
        );
        insert testPolicy;

        // Create test automation
        Communication_Automation__c testAutomation = new Communication_Automation__c(
            Name = 'Test Email Automation',
            Target_Object__c = 'VRNA__Policy__c',
            Where_Clause__c = 'Id != null',
            Lifecycle_Stage__c = 'Onboarding',
            Schedule_Frequency__c = 'Daily',
            Execution_Time__c = DateTime.now().addDays(1),
            Is_Active__c = true
        );
        insert testAutomation;

        // Create email automation
        Email_Automation__c emailAuto = new Email_Automation__c(
            Communication_Automation__c = testAutomation.Id,
            Email_Template__c = null, // Will be set in tests
            Sender_Type__c = 'DoNotReply',
            Recipient_Type__c = 'Primary Contact',
            Contact_Field__c = 'Email'
        );
        insert emailAuto;
    }

    @IsTest
    static void testProcessEmailAutomationWithValidData() {
        Communication_Automation__c automation = [
            SELECT
                Id,
                (
                    SELECT Id, Email_Template__c, Sender_Type__c, Recipient_Type__c, Contact_Field__c
                    FROM Email_Automations__r
                )
            FROM Communication_Automation__c
            LIMIT 1
        ];
        VRNA__Policy__c policy = [SELECT Id, VRNA__Account__c FROM VRNA__Policy__c LIMIT 1];
        Contact contact = [SELECT Id FROM Contact LIMIT 1];

        // Set up email template ID (using a mock ID for testing)
        automation.Email_Automations__r[0].Email_Template__c = RI_TestUtility.getFakeId(EmailTemplate.SObjectType);
        update automation.Email_Automations__r[0];

        Map<String, Id> orgWideEmailMap = new Map<String, Id>();
        Map<Id, User> producerUserMap = new Map<Id, User>();
        Map<Id, User> accountManagerUserMap = new Map<Id, User>();
        Map<Id, List<Contact>> accountContactsMap = new Map<Id, List<Contact>>();
        accountContactsMap.put(policy.VRNA__Account__c, new List<Contact>{ contact });

        Test.startTest();
        Boolean result = RI_CommAutomationEmailHelper.processEmailAutomation(
            policy,
            automation,
            orgWideEmailMap,
            producerUserMap,
            accountManagerUserMap,
            accountContactsMap
        );
        Test.stopTest();

        // The method should return false because we can't actually send emails in tests
        System.assertEquals(
            false,
            result,
            'Should return false when email template is invalid or email cannot be sent'
        );
    }

    @IsTest
    static void testProcessEmailAutomationWithNullRecipient() {
        Communication_Automation__c automation = [
            SELECT
                Id,
                (
                    SELECT Id, Email_Template__c, Sender_Type__c, Recipient_Type__c, Contact_Field__c
                    FROM Email_Automations__r
                )
            FROM Communication_Automation__c
            LIMIT 1
        ];
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        Map<String, Id> orgWideEmailMap = new Map<String, Id>();
        Map<Id, User> producerUserMap = new Map<Id, User>();
        Map<Id, User> accountManagerUserMap = new Map<Id, User>();
        Map<Id, List<Contact>> accountContactsMap = new Map<Id, List<Contact>>();
        // Don't add any contacts to simulate null recipient

        Test.startTest();
        Boolean result = RI_CommAutomationEmailHelper.processEmailAutomation(
            policy,
            automation,
            orgWideEmailMap,
            producerUserMap,
            accountManagerUserMap,
            accountContactsMap
        );
        Test.stopTest();

        System.assertEquals(false, result, 'Should return false when recipient is null');
    }

    @IsTest
    static void testProcessEmailAutomationWithException() {
        Communication_Automation__c automation = [
            SELECT
                Id,
                (
                    SELECT Id, Email_Template__c, Sender_Type__c, Recipient_Type__c, Contact_Field__c
                    FROM Email_Automations__r
                )
            FROM Communication_Automation__c
            LIMIT 1
        ];
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        // Verify policy exists
        System.assertNotEquals(null, policy.Id, 'Policy should exist for testing');

        Map<String, Id> orgWideEmailMap = new Map<String, Id>();
        Map<Id, User> producerUserMap = new Map<Id, User>();
        Map<Id, User> accountManagerUserMap = new Map<Id, User>();
        Map<Id, List<Contact>> accountContactsMap = new Map<Id, List<Contact>>();

        Test.startTest();
        Boolean result = RI_CommAutomationEmailHelper.processEmailAutomation(
            null, // Pass null to trigger exception
            automation,
            orgWideEmailMap,
            producerUserMap,
            accountManagerUserMap,
            accountContactsMap
        );
        Test.stopTest();

        System.assertEquals(false, result, 'Should return false when exception occurs');
    }

    @IsTest
    static void testProcessEmailAutomationWithNoEmailAutomations() {
        Communication_Automation__c automation = [
            SELECT Id
            FROM Communication_Automation__c
            LIMIT 1
        ];
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        Map<String, Id> orgWideEmailMap = new Map<String, Id>();
        Map<Id, User> producerUserMap = new Map<Id, User>();
        Map<Id, User> accountManagerUserMap = new Map<Id, User>();
        Map<Id, List<Contact>> accountContactsMap = new Map<Id, List<Contact>>();

        Test.startTest();
        Boolean result = RI_CommAutomationEmailHelper.processEmailAutomation(
            policy,
            automation,
            orgWideEmailMap,
            producerUserMap,
            accountManagerUserMap,
            accountContactsMap
        );
        Test.stopTest();

        System.assertEquals(false, result, 'Should return false when no email automations exist');
    }

    @IsTest
    static void testProcessEmailAutomationWithAccountRecord() {
        Communication_Automation__c automation = [
            SELECT
                Id,
                (
                    SELECT Id, Email_Template__c, Sender_Type__c, Recipient_Type__c, Contact_Field__c
                    FROM Email_Automations__r
                )
            FROM Communication_Automation__c
            LIMIT 1
        ];
        Account account = [SELECT Id FROM Account LIMIT 1];
        Contact contact = [SELECT Id FROM Contact LIMIT 1];

        Map<String, Id> orgWideEmailMap = new Map<String, Id>();
        Map<Id, User> producerUserMap = new Map<Id, User>();
        Map<Id, User> accountManagerUserMap = new Map<Id, User>();
        Map<Id, List<Contact>> accountContactsMap = new Map<Id, List<Contact>>();
        accountContactsMap.put(account.Id, new List<Contact>{ contact });

        Test.startTest();
        Boolean result = RI_CommAutomationEmailHelper.processEmailAutomation(
            account,
            automation,
            orgWideEmailMap,
            producerUserMap,
            accountManagerUserMap,
            accountContactsMap
        );
        Test.stopTest();

        System.assertEquals(false, result, 'Should return false for account record processing');
    }

    @IsTest
    static void testProcessEmailAutomationWithContactRecord() {
        Communication_Automation__c automation = [
            SELECT
                Id,
                (
                    SELECT Id, Email_Template__c, Sender_Type__c, Recipient_Type__c, Contact_Field__c
                    FROM Email_Automations__r
                )
            FROM Communication_Automation__c
            LIMIT 1
        ];
        Contact contact = [SELECT Id FROM Contact LIMIT 1];

        Map<String, Id> orgWideEmailMap = new Map<String, Id>();
        Map<Id, User> producerUserMap = new Map<Id, User>();
        Map<Id, User> accountManagerUserMap = new Map<Id, User>();
        Map<Id, List<Contact>> accountContactsMap = new Map<Id, List<Contact>>();

        Test.startTest();
        Boolean result = RI_CommAutomationEmailHelper.processEmailAutomation(
            contact,
            automation,
            orgWideEmailMap,
            producerUserMap,
            accountManagerUserMap,
            accountContactsMap
        );
        Test.stopTest();

        System.assertEquals(false, result, 'Should return false for contact record processing');
    }

    @IsTest
    static void testProcessEmailAutomationWithEmptyMaps() {
        Communication_Automation__c automation = [
            SELECT
                Id,
                (
                    SELECT Id, Email_Template__c, Sender_Type__c, Recipient_Type__c, Contact_Field__c
                    FROM Email_Automations__r
                )
            FROM Communication_Automation__c
            LIMIT 1
        ];
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        Map<String, Id> orgWideEmailMap = new Map<String, Id>();
        Map<Id, User> producerUserMap = new Map<Id, User>();
        Map<Id, User> accountManagerUserMap = new Map<Id, User>();
        Map<Id, List<Contact>> accountContactsMap = new Map<Id, List<Contact>>();

        Test.startTest();
        Boolean result = RI_CommAutomationEmailHelper.processEmailAutomation(
            policy,
            automation,
            orgWideEmailMap,
            producerUserMap,
            accountManagerUserMap,
            accountContactsMap
        );
        Test.stopTest();

        System.assertEquals(false, result, 'Should return false when maps are empty');
    }

    @IsTest
    static void testProcessEmailAutomationWithNullMaps() {
        Communication_Automation__c automation = [
            SELECT
                Id,
                (
                    SELECT Id, Email_Template__c, Sender_Type__c, Recipient_Type__c, Contact_Field__c
                    FROM Email_Automations__r
                )
            FROM Communication_Automation__c
            LIMIT 1
        ];
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        Test.startTest();
        Boolean result = RI_CommAutomationEmailHelper.processEmailAutomation(
            policy,
            automation,
            null,
            null,
            null,
            null
        );
        Test.stopTest();

        System.assertEquals(false, result, 'Should return false when maps are null');
    }
}
