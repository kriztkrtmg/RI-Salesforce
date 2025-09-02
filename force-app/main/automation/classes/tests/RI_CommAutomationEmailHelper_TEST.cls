/**
 * @description Comprehensive test class for RI_CommAutomationEmailHelper
 * @author Binod Mishra
 * @date 2024
 */
@IsTest
private class RI_CommAutomationEmailHelper_TEST {
    @IsTest
    static void testProcessEmailAutomationWithValidData() {
        // Create test data
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;

        Contact testContact = new Contact(
            FirstName = 'Test',
            LastName = 'Contact',
            Email = 'test@example.com',
            AccountId = testAccount.Id
        );
        insert testContact;

        VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Active', true);

        Communication_Automation__c testAutomation = new Communication_Automation__c(
            Name = 'Test Email Automation',
            Target_Object__c = 'VRNA__Policy__c',
            Where_Clause__c = 'Status__c = \'Active\'',
            Lifecycle_Stage__c = 'Onboarding',
            Schedule_Frequency__c = 'Daily',
            Execution_Time__c = DateTime.now().addDays(1),
            Is_Active__c = true
        );
        insert testAutomation;

        Email_Automation__c emailAuto = new Email_Automation__c(
            Communication_Automation__c = testAutomation.Id,
            Email_Template__c = null,
            Sender_Type__c = 'DoNotReply',
            Recipient_Type__c = 'Primary Contact',
            Contact_Field__c = 'Email'
        );
        insert emailAuto;

        // Query the automation with related records
        Communication_Automation__c automation = [
            SELECT
                Id,
                (
                    SELECT Id, Email_Template__c, Sender_Type__c, Recipient_Type__c, Contact_Field__c
                    FROM Email_Automations__r
                )
            FROM Communication_Automation__c
            WHERE Id = :testAutomation.Id
        ];

        Map<String, Id> orgWideEmailMap = new Map<String, Id>{
            'donotreply@renegadeinsurance.com' => UserInfo.getUserId()
        };
        Map<Id, User> producerUserMap = new Map<Id, User>();
        Map<Id, User> accountManagerUserMap = new Map<Id, User>();
        Map<Id, List<Contact>> accountContactsMap = new Map<Id, List<Contact>>();
        accountContactsMap.put(testAccount.Id, new List<Contact>{ testContact });

        Test.startTest();

        Boolean result = RI_CommAutomationEmailHelper.processEmailAutomation(
            testPolicy,
            automation,
            orgWideEmailMap,
            producerUserMap,
            accountManagerUserMap,
            accountContactsMap
        );

        Test.stopTest();

        System.assertEquals(false, result, 'Should return false when email template is null');
    }

    @IsTest
    static void testProcessEmailAutomationWithNullAutomation() {
        // Create test data
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;

        VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Active', true);

        Map<String, Id> orgWideEmailMap = new Map<String, Id>();
        Map<Id, User> producerUserMap = new Map<Id, User>();
        Map<Id, User> accountManagerUserMap = new Map<Id, User>();
        Map<Id, List<Contact>> accountContactsMap = new Map<Id, List<Contact>>();

        Test.startTest();

        Boolean result = RI_CommAutomationEmailHelper.processEmailAutomation(
            testPolicy,
            null,
            orgWideEmailMap,
            producerUserMap,
            accountManagerUserMap,
            accountContactsMap
        );

        Test.stopTest();

        System.assertEquals(false, result, 'Should return false when automation is null');
    }

    @IsTest
    static void testProcessEmailAutomationWithNullTargetRecord() {
        // Create test data
        Communication_Automation__c testAutomation = new Communication_Automation__c(
            Name = 'Test Email Automation',
            Target_Object__c = 'VRNA__Policy__c',
            Where_Clause__c = 'Status__c = \'Active\'',
            Lifecycle_Stage__c = 'Onboarding',
            Schedule_Frequency__c = 'Daily',
            Execution_Time__c = DateTime.now().addDays(1),
            Is_Active__c = true
        );
        insert testAutomation;

        Email_Automation__c emailAuto = new Email_Automation__c(
            Communication_Automation__c = testAutomation.Id,
            Email_Template__c = null,
            Sender_Type__c = 'DoNotReply',
            Recipient_Type__c = 'Primary Contact',
            Contact_Field__c = 'Email'
        );
        insert emailAuto;

        Communication_Automation__c automation = [
            SELECT
                Id,
                (
                    SELECT Id, Email_Template__c, Sender_Type__c, Recipient_Type__c, Contact_Field__c
                    FROM Email_Automations__r
                )
            FROM Communication_Automation__c
            WHERE Id = :testAutomation.Id
        ];

        Map<String, Id> orgWideEmailMap = new Map<String, Id>();
        Map<Id, User> producerUserMap = new Map<Id, User>();
        Map<Id, User> accountManagerUserMap = new Map<Id, User>();
        Map<Id, List<Contact>> accountContactsMap = new Map<Id, List<Contact>>();

        Test.startTest();

        Boolean result = RI_CommAutomationEmailHelper.processEmailAutomation(
            null,
            automation,
            orgWideEmailMap,
            producerUserMap,
            accountManagerUserMap,
            accountContactsMap
        );

        Test.stopTest();

        System.assertEquals(false, result, 'Should return false when target record is null');
    }

    @IsTest
    static void testProcessEmailAutomationWithEmptyEmailAutomations() {
        // Create test data
        Communication_Automation__c testAutomation = new Communication_Automation__c(
            Name = 'Test Email Automation',
            Target_Object__c = 'VRNA__Policy__c',
            Where_Clause__c = 'Status__c = \'Active\'',
            Lifecycle_Stage__c = 'Onboarding',
            Schedule_Frequency__c = 'Daily',
            Execution_Time__c = DateTime.now().addDays(1),
            Is_Active__c = true
        );
        insert testAutomation;

        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;

        VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Active', true);

        Communication_Automation__c automation = [
            SELECT
                Id,
                (
                    SELECT Id, Email_Template__c, Sender_Type__c, Recipient_Type__c, Contact_Field__c
                    FROM Email_Automations__r
                )
            FROM Communication_Automation__c
            WHERE Id = :testAutomation.Id
        ];

        Map<String, Id> orgWideEmailMap = new Map<String, Id>();
        Map<Id, User> producerUserMap = new Map<Id, User>();
        Map<Id, User> accountManagerUserMap = new Map<Id, User>();
        Map<Id, List<Contact>> accountContactsMap = new Map<Id, List<Contact>>();

        Test.startTest();

        Boolean result = RI_CommAutomationEmailHelper.processEmailAutomation(
            testPolicy,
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
    static void testProcessEmailAutomationWithNullMaps() {
        // Create test data
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;

        VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Active', true);

        Communication_Automation__c testAutomation = new Communication_Automation__c(
            Name = 'Test Email Automation',
            Target_Object__c = 'VRNA__Policy__c',
            Where_Clause__c = 'Status__c = \'Active\'',
            Lifecycle_Stage__c = 'Onboarding',
            Schedule_Frequency__c = 'Daily',
            Execution_Time__c = DateTime.now().addDays(1),
            Is_Active__c = true
        );
        insert testAutomation;

        Email_Automation__c emailAuto = new Email_Automation__c(
            Communication_Automation__c = testAutomation.Id,
            Email_Template__c = null,
            Sender_Type__c = 'DoNotReply',
            Recipient_Type__c = 'Primary Contact',
            Contact_Field__c = 'Email'
        );
        insert emailAuto;

        Communication_Automation__c automation = [
            SELECT
                Id,
                (
                    SELECT Id, Email_Template__c, Sender_Type__c, Recipient_Type__c, Contact_Field__c
                    FROM Email_Automations__r
                )
            FROM Communication_Automation__c
            WHERE Id = :testAutomation.Id
        ];

        Test.startTest();

        Boolean result = RI_CommAutomationEmailHelper.processEmailAutomation(
            testPolicy,
            automation,
            null,
            null,
            null,
            null
        );

        Test.stopTest();

        System.assertEquals(false, result, 'Should return false when maps are null');
    }

    @IsTest
    static void testProcessEmailAutomationWithAccountRecord() {
        // Create test data
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;

        Contact testContact = new Contact(
            FirstName = 'Test',
            LastName = 'Contact',
            Email = 'test@example.com',
            AccountId = testAccount.Id
        );
        insert testContact;

        Communication_Automation__c testAutomation = new Communication_Automation__c(
            Name = 'Test Email Automation',
            Target_Object__c = 'Account',
            Where_Clause__c = 'Name = \'Test Account\'',
            Lifecycle_Stage__c = 'Onboarding',
            Schedule_Frequency__c = 'Daily',
            Execution_Time__c = DateTime.now().addDays(1),
            Is_Active__c = true
        );
        insert testAutomation;

        Email_Automation__c emailAuto = new Email_Automation__c(
            Communication_Automation__c = testAutomation.Id,
            Email_Template__c = null,
            Sender_Type__c = 'DoNotReply',
            Recipient_Type__c = 'Primary Contact',
            Contact_Field__c = 'Email'
        );
        insert emailAuto;

        Communication_Automation__c automation = [
            SELECT
                Id,
                (
                    SELECT Id, Email_Template__c, Sender_Type__c, Recipient_Type__c, Contact_Field__c
                    FROM Email_Automations__r
                )
            FROM Communication_Automation__c
            WHERE Id = :testAutomation.Id
        ];

        Map<String, Id> orgWideEmailMap = new Map<String, Id>{
            'donotreply@renegadeinsurance.com' => UserInfo.getUserId()
        };
        Map<Id, User> producerUserMap = new Map<Id, User>();
        Map<Id, User> accountManagerUserMap = new Map<Id, User>();
        Map<Id, List<Contact>> accountContactsMap = new Map<Id, List<Contact>>();
        accountContactsMap.put(testAccount.Id, new List<Contact>{ testContact });

        Test.startTest();

        Boolean result = RI_CommAutomationEmailHelper.processEmailAutomation(
            testAccount,
            automation,
            orgWideEmailMap,
            producerUserMap,
            accountManagerUserMap,
            accountContactsMap
        );

        Test.stopTest();

        System.assertEquals(false, result, 'Should return false when email template is null');
    }

    @IsTest
    static void testProcessEmailAutomationWithContactRecord() {
        // Create test data
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;

        Contact testContact = new Contact(
            FirstName = 'Test',
            LastName = 'Contact',
            Email = 'test@example.com',
            AccountId = testAccount.Id
        );
        insert testContact;

        Communication_Automation__c testAutomation = new Communication_Automation__c(
            Name = 'Test Email Automation',
            Target_Object__c = 'Contact',
            Where_Clause__c = 'Email = \'test@example.com\'',
            Lifecycle_Stage__c = 'Onboarding',
            Schedule_Frequency__c = 'Daily',
            Execution_Time__c = DateTime.now().addDays(1),
            Is_Active__c = true
        );
        insert testAutomation;

        Email_Automation__c emailAuto = new Email_Automation__c(
            Communication_Automation__c = testAutomation.Id,
            Email_Template__c = null,
            Sender_Type__c = 'DoNotReply',
            Recipient_Type__c = 'Primary Contact',
            Contact_Field__c = 'Email'
        );
        insert emailAuto;

        Communication_Automation__c automation = [
            SELECT
                Id,
                (
                    SELECT Id, Email_Template__c, Sender_Type__c, Recipient_Type__c, Contact_Field__c
                    FROM Email_Automations__r
                )
            FROM Communication_Automation__c
            WHERE Id = :testAutomation.Id
        ];

        Map<String, Id> orgWideEmailMap = new Map<String, Id>{
            'donotreply@renegadeinsurance.com' => UserInfo.getUserId()
        };
        Map<Id, User> producerUserMap = new Map<Id, User>();
        Map<Id, User> accountManagerUserMap = new Map<Id, User>();
        Map<Id, List<Contact>> accountContactsMap = new Map<Id, List<Contact>>();

        Test.startTest();

        Boolean result = RI_CommAutomationEmailHelper.processEmailAutomation(
            testContact,
            automation,
            orgWideEmailMap,
            producerUserMap,
            accountManagerUserMap,
            accountContactsMap
        );

        Test.stopTest();

        System.assertEquals(false, result, 'Should return false when email template is null');
    }
}
