/**
 * @description Comprehensive test class for RI_CommAutomationEmailHelperUtils
 * @author Binod Mishra
 * @date 2024
 */
@IsTest
private class RI_CommAutomationEmailHelperUtils_TEST {
    @IsTest
    static void testGetEmailRecipientWithPrimaryContact() {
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

        VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Active', false);
        insert testPolicy;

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
            SELECT Id, Target_Object__c
            FROM Communication_Automation__c
            WHERE Id = :testAutomation.Id
        ];
        Email_Automation__c emailAutomation = [
            SELECT Id, Recipient_Type__c
            FROM Email_Automation__c
            WHERE Id = :emailAuto.Id
        ];
        VRNA__Policy__c policy = [SELECT Id, VRNA__Account__c FROM VRNA__Policy__c WHERE Id = :testPolicy.Id];

        Map<Id, List<Contact>> accountContactsMap = new Map<Id, List<Contact>>();
        accountContactsMap.put(testAccount.Id, new List<Contact>{ testContact });

        Test.startTest();

        Id result = RI_CommAutomationEmailHelperUtils.getEmailRecipient(
            policy,
            emailAutomation,
            automation,
            accountContactsMap
        );

        Test.stopTest();

        System.assertEquals(testContact.Id, result, 'Should return contact ID for primary contact recipient');
    }

    @IsTest
    static void testGetEmailRecipientWithPrimaryProducer() {
        // Create test data
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;

        VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Active', false);
        insert testPolicy;
        // Don't set Primary Producer as it may not be a valid User ID in test context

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
            Recipient_Type__c = 'Primary Producer',
            Contact_Field__c = 'Email'
        );
        insert emailAuto;

        Communication_Automation__c automation = [
            SELECT Id, Target_Object__c
            FROM Communication_Automation__c
            WHERE Id = :testAutomation.Id
        ];
        Email_Automation__c emailAutomation = [
            SELECT Id, Recipient_Type__c
            FROM Email_Automation__c
            WHERE Id = :emailAuto.Id
        ];
        VRNA__Policy__c policy = [SELECT Id, VRNA__Primary_Producer__c FROM VRNA__Policy__c WHERE Id = :testPolicy.Id];

        Map<Id, List<Contact>> accountContactsMap = new Map<Id, List<Contact>>();

        Test.startTest();

        Id result = RI_CommAutomationEmailHelperUtils.getEmailRecipient(
            policy,
            emailAutomation,
            automation,
            accountContactsMap
        );

        Test.stopTest();

        System.assertEquals(null, result, 'Should return null when no primary producer is set');
    }

    @IsTest
    static void testGetEmailRecipientWithAccountManager() {
        // Create test data
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;

        VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Active', false);
        insert testPolicy;
        // Don't set Account Manager as it may not be a valid User ID in test context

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
            Recipient_Type__c = 'Account Manager',
            Contact_Field__c = 'Email'
        );
        insert emailAuto;

        Communication_Automation__c automation = [
            SELECT Id, Target_Object__c
            FROM Communication_Automation__c
            WHERE Id = :testAutomation.Id
        ];
        Email_Automation__c emailAutomation = [
            SELECT Id, Recipient_Type__c
            FROM Email_Automation__c
            WHERE Id = :emailAuto.Id
        ];
        VRNA__Policy__c policy = [SELECT Id, VRNA__Account_Manager__c FROM VRNA__Policy__c WHERE Id = :testPolicy.Id];

        Map<Id, List<Contact>> accountContactsMap = new Map<Id, List<Contact>>();

        Test.startTest();

        Id result = RI_CommAutomationEmailHelperUtils.getEmailRecipient(
            policy,
            emailAutomation,
            automation,
            accountContactsMap
        );

        Test.stopTest();

        System.assertEquals(null, result, 'Should return null when no account manager is set');
    }

    @IsTest
    static void testGetEmailRecipientWithOwner() {
        // Create test data
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;

        VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Active', false);
        insert testPolicy;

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
            Recipient_Type__c = 'Owner',
            Contact_Field__c = 'Email'
        );
        insert emailAuto;

        Communication_Automation__c automation = [
            SELECT Id, Target_Object__c
            FROM Communication_Automation__c
            WHERE Id = :testAutomation.Id
        ];
        Email_Automation__c emailAutomation = [
            SELECT Id, Recipient_Type__c
            FROM Email_Automation__c
            WHERE Id = :emailAuto.Id
        ];
        VRNA__Policy__c policy = [SELECT Id, OwnerId FROM VRNA__Policy__c WHERE Id = :testPolicy.Id];

        Map<Id, List<Contact>> accountContactsMap = new Map<Id, List<Contact>>();

        Test.startTest();

        Id result = RI_CommAutomationEmailHelperUtils.getEmailRecipient(
            policy,
            emailAutomation,
            automation,
            accountContactsMap
        );

        Test.stopTest();

        System.assertEquals(policy.OwnerId, result, 'Should return owner ID for owner recipient');
    }

    @IsTest
    static void testGetEmailRecipientWithCustomField() {
        // Create test data
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;

        VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Active', false);
        insert testPolicy;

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
            Recipient_Type__c = 'Custom Field',
            Contact_Field__c = 'VRNA__Account__c'
        );
        insert emailAuto;

        Communication_Automation__c automation = [
            SELECT Id, Target_Object__c
            FROM Communication_Automation__c
            WHERE Id = :testAutomation.Id
        ];
        Email_Automation__c emailAutomation = [
            SELECT Id, Recipient_Type__c, Contact_Field__c
            FROM Email_Automation__c
            WHERE Id = :emailAuto.Id
        ];
        VRNA__Policy__c policy = [SELECT Id, VRNA__Account__c FROM VRNA__Policy__c WHERE Id = :testPolicy.Id];

        Map<Id, List<Contact>> accountContactsMap = new Map<Id, List<Contact>>();

        Test.startTest();

        Id result = RI_CommAutomationEmailHelperUtils.getEmailRecipient(
            policy,
            emailAutomation,
            automation,
            accountContactsMap
        );

        Test.stopTest();

        System.assertEquals(
            policy.VRNA__Account__c,
            result,
            'Should return custom field value for custom field recipient'
        );
    }

    @IsTest
    static void testGetEmailRecipientWithNullParameters() {
        Test.startTest();

        Id result = RI_CommAutomationEmailHelperUtils.getEmailRecipient(null, null, null, null);

        Test.stopTest();

        System.assertEquals(null, result, 'Should return null for null parameters');
    }

    @IsTest
    static void testGetEmailRecipientWithAccountObject() {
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
            SELECT Id, Target_Object__c
            FROM Communication_Automation__c
            WHERE Id = :testAutomation.Id
        ];
        Email_Automation__c emailAutomation = [
            SELECT Id, Recipient_Type__c
            FROM Email_Automation__c
            WHERE Id = :emailAuto.Id
        ];

        Map<Id, List<Contact>> accountContactsMap = new Map<Id, List<Contact>>();
        accountContactsMap.put(testAccount.Id, new List<Contact>{ testContact });

        Test.startTest();

        Id result = RI_CommAutomationEmailHelperUtils.getEmailRecipient(
            testAccount,
            emailAutomation,
            automation,
            accountContactsMap
        );

        Test.stopTest();

        System.assertEquals(testContact.Id, result, 'Should return contact ID for account object');
    }

    @IsTest
    static void testGetEmailRecipientWithContactObject() {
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
            SELECT Id, Target_Object__c
            FROM Communication_Automation__c
            WHERE Id = :testAutomation.Id
        ];
        Email_Automation__c emailAutomation = [
            SELECT Id, Recipient_Type__c
            FROM Email_Automation__c
            WHERE Id = :emailAuto.Id
        ];

        Map<Id, List<Contact>> accountContactsMap = new Map<Id, List<Contact>>();

        Test.startTest();

        Id result = RI_CommAutomationEmailHelperUtils.getEmailRecipient(
            testContact,
            emailAutomation,
            automation,
            accountContactsMap
        );

        Test.stopTest();

        System.assertEquals(testContact.Id, result, 'Should return contact ID for contact object');
    }

    @IsTest
    static void testSetEmailSenderWithDoNotReply() {
        // Create test data
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;

        VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Active', false);
        insert testPolicy;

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
            SELECT Id, Target_Object__c
            FROM Communication_Automation__c
            WHERE Id = :testAutomation.Id
        ];
        Email_Automation__c emailAutomation = [
            SELECT Id, Sender_Type__c
            FROM Email_Automation__c
            WHERE Id = :emailAuto.Id
        ];
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c WHERE Id = :testPolicy.Id];

        Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
        Map<String, Id> orgWideEmailMap = new Map<String, Id>{
            'donotreply@renegadeinsurance.com' => UserInfo.getUserId()
        };
        Map<Id, User> producerUserMap = new Map<Id, User>();
        Map<Id, User> accountManagerUserMap = new Map<Id, User>();

        Test.startTest();

        Id result = RI_CommAutomationEmailHelperUtils.setEmailSender(
            email,
            emailAutomation,
            policy,
            automation,
            orgWideEmailMap,
            producerUserMap,
            accountManagerUserMap
        );

        Test.stopTest();

        System.assertEquals(UserInfo.getUserId(), result, 'Should return org wide email ID for DoNotReply sender');
    }

    @IsTest
    static void testSetEmailSenderWithPrimaryProducer() {
        // Create test data
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;

        VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Active', false);
        insert testPolicy;
        // Don't set Primary Producer as it may not be a valid User ID in test context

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
            Sender_Type__c = 'PrimaryProducer',
            Recipient_Type__c = 'Primary Contact',
            Contact_Field__c = 'Email'
        );
        insert emailAuto;

        Communication_Automation__c automation = [
            SELECT Id, Target_Object__c
            FROM Communication_Automation__c
            WHERE Id = :testAutomation.Id
        ];
        Email_Automation__c emailAutomation = [
            SELECT Id, Sender_Type__c
            FROM Email_Automation__c
            WHERE Id = :emailAuto.Id
        ];
        VRNA__Policy__c policy = [SELECT Id, VRNA__Primary_Producer__c FROM VRNA__Policy__c WHERE Id = :testPolicy.Id];

        Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
        Map<String, Id> orgWideEmailMap = new Map<String, Id>{
            'donotreply@renegadeinsurance.com' => UserInfo.getUserId(),
            'test@example.com' => UserInfo.getUserId()
        };
        Map<Id, User> producerUserMap = new Map<Id, User>();
        User currentUser = [SELECT Id, Email FROM User WHERE Id = :UserInfo.getUserId()];
        producerUserMap.put(currentUser.Id, currentUser);
        Map<Id, User> accountManagerUserMap = new Map<Id, User>();

        Test.startTest();

        Id result = RI_CommAutomationEmailHelperUtils.setEmailSender(
            email,
            emailAutomation,
            policy,
            automation,
            orgWideEmailMap,
            producerUserMap,
            accountManagerUserMap
        );

        Test.stopTest();

        System.assertEquals(
            UserInfo.getUserId(),
            result,
            'Should return default org wide email ID when no primary producer is set'
        );
    }

    @IsTest
    static void testSetEmailSenderWithAccountManager() {
        // Create test data
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;

        VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Active', false);
        insert testPolicy;
        // Don't set Account Manager as it may not be a valid User ID in test context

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
            Sender_Type__c = 'AccountManager',
            Recipient_Type__c = 'Primary Contact',
            Contact_Field__c = 'Email'
        );
        insert emailAuto;

        Communication_Automation__c automation = [
            SELECT Id, Target_Object__c
            FROM Communication_Automation__c
            WHERE Id = :testAutomation.Id
        ];
        Email_Automation__c emailAutomation = [
            SELECT Id, Sender_Type__c
            FROM Email_Automation__c
            WHERE Id = :emailAuto.Id
        ];
        VRNA__Policy__c policy = [SELECT Id, VRNA__Account_Manager__c FROM VRNA__Policy__c WHERE Id = :testPolicy.Id];

        Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
        Map<String, Id> orgWideEmailMap = new Map<String, Id>{
            'donotreply@renegadeinsurance.com' => UserInfo.getUserId(),
            'test@example.com' => UserInfo.getUserId()
        };
        Map<Id, User> producerUserMap = new Map<Id, User>();
        Map<Id, User> accountManagerUserMap = new Map<Id, User>();
        User currentUser = [SELECT Id, Email FROM User WHERE Id = :UserInfo.getUserId()];
        accountManagerUserMap.put(currentUser.Id, currentUser);

        Test.startTest();

        Id result = RI_CommAutomationEmailHelperUtils.setEmailSender(
            email,
            emailAutomation,
            policy,
            automation,
            orgWideEmailMap,
            producerUserMap,
            accountManagerUserMap
        );

        Test.stopTest();

        System.assertEquals(
            UserInfo.getUserId(),
            result,
            'Should return default org wide email ID when no account manager is set'
        );
    }

    @IsTest
    static void testSetEmailSenderWithOwner() {
        // Create test data
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;

        VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Active', false);
        insert testPolicy;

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
            Sender_Type__c = 'Owner',
            Recipient_Type__c = 'Primary Contact',
            Contact_Field__c = 'Email'
        );
        insert emailAuto;

        Communication_Automation__c automation = [
            SELECT Id, Target_Object__c
            FROM Communication_Automation__c
            WHERE Id = :testAutomation.Id
        ];
        Email_Automation__c emailAutomation = [
            SELECT Id, Sender_Type__c
            FROM Email_Automation__c
            WHERE Id = :emailAuto.Id
        ];
        VRNA__Policy__c policy = [SELECT Id, OwnerId FROM VRNA__Policy__c WHERE Id = :testPolicy.Id];

        Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
        Map<String, Id> orgWideEmailMap = new Map<String, Id>{
            'donotreply@renegadeinsurance.com' => UserInfo.getUserId(),
            'test@example.com' => UserInfo.getUserId()
        };
        Map<Id, User> producerUserMap = new Map<Id, User>();
        Map<Id, User> accountManagerUserMap = new Map<Id, User>();

        Test.startTest();

        Id result = RI_CommAutomationEmailHelperUtils.setEmailSender(
            email,
            emailAutomation,
            policy,
            automation,
            orgWideEmailMap,
            producerUserMap,
            accountManagerUserMap
        );

        Test.stopTest();

        System.assertEquals(null, result, 'Should return null for owner sender when no org wide email is configured');
    }
}
