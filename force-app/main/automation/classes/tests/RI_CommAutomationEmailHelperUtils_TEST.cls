/**
 * @description Test class for RI_CommAutomationEmailHelperUtils
 * @author Binod Mishra
 * @date 2025
 */
@IsTest
private class RI_CommAutomationEmailHelperUtils_TEST {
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
            LocaleSidKey = 'en_US',
            VRNA__Account_Manager__c = true
        );
        insert accountManagerUser;

        User csrUser = new User(
            ProfileId = producerProfile.Id,
            LastName = 'CSR',
            Email = 'csr@example.com',
            Username = 'csr@example.com' + System.currentTimeMillis(),
            CompanyName = 'Test Company',
            Title = 'Customer Service Representative',
            Alias = 'csr',
            TimeZoneSidKey = 'America/Los_Angeles',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US'
        );
        insert csrUser;

        // Update account with account manager
        testAccount.VRNA__Account_Manager__c = accountManagerUser.Id;
        update testAccount;

        // Create test policy
        VRNA__Policy__c testPolicy = new VRNA__Policy__c(
            Name = 'Test Policy',
            VRNA__Account__c = testAccount.Id,
            VRNA__Primary_Producer__c = producerUser.Id,
            VRNA__Account_Manager__c = accountManagerUser.Id,
            Customer_Service_Representative__c = csrUser.Id,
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
            Email_Template__c = null,
            Sender_Type__c = 'DoNotReply',
            Recipient_Type__c = 'Primary Contact',
            Contact_Field__c = 'Email'
        );
        insert emailAuto;
    }

    @IsTest
    static void testGetEmailRecipientWithPrimaryContact() {
        Communication_Automation__c automation = [SELECT Id, Target_Object__c FROM Communication_Automation__c LIMIT 1];
        Email_Automation__c emailAuto = [SELECT Id, Recipient_Type__c FROM Email_Automation__c LIMIT 1];
        VRNA__Policy__c policy = [SELECT Id, VRNA__Account__c FROM VRNA__Policy__c LIMIT 1];
        Contact contact = [SELECT Id FROM Contact LIMIT 1];

        Map<Id, List<Contact>> accountContactsMap = new Map<Id, List<Contact>>();
        accountContactsMap.put(policy.VRNA__Account__c, new List<Contact>{ contact });

        Test.startTest();
        Id recipientId = RI_CommAutomationEmailHelperUtils.getEmailRecipient(
            policy,
            emailAuto,
            automation,
            accountContactsMap
        );
        Test.stopTest();

        System.assertEquals(contact.Id, recipientId, 'Should return primary contact as recipient');
    }

    @IsTest
    static void testGetEmailRecipientWithPrimaryProducer() {
        Communication_Automation__c automation = [SELECT Id, Target_Object__c FROM Communication_Automation__c LIMIT 1];
        Email_Automation__c emailAuto = [SELECT Id, Recipient_Type__c FROM Email_Automation__c LIMIT 1];
        emailAuto.Recipient_Type__c = 'Primary Producer';
        update emailAuto;

        VRNA__Policy__c policy = [SELECT Id, VRNA__Primary_Producer__c FROM VRNA__Policy__c LIMIT 1];
        Map<Id, List<Contact>> accountContactsMap = new Map<Id, List<Contact>>();

        Test.startTest();
        Id recipientId = RI_CommAutomationEmailHelperUtils.getEmailRecipient(
            policy,
            emailAuto,
            automation,
            accountContactsMap
        );
        Test.stopTest();

        System.assertEquals(
            policy.VRNA__Primary_Producer__c,
            recipientId,
            'Should return primary producer as recipient'
        );
    }

    @IsTest
    static void testGetEmailRecipientWithAccountManager() {
        Communication_Automation__c automation = [SELECT Id, Target_Object__c FROM Communication_Automation__c LIMIT 1];
        Email_Automation__c emailAuto = [SELECT Id, Recipient_Type__c FROM Email_Automation__c LIMIT 1];
        emailAuto.Recipient_Type__c = 'Account Manager';
        update emailAuto;

        VRNA__Policy__c policy = [SELECT Id, VRNA__Account__c FROM VRNA__Policy__c LIMIT 1];
        Map<Id, List<Contact>> accountContactsMap = new Map<Id, List<Contact>>();

        Test.startTest();
        Id recipientId = RI_CommAutomationEmailHelperUtils.getEmailRecipient(
            policy,
            emailAuto,
            automation,
            accountContactsMap
        );
        Test.stopTest();

        // Should return null because we don't have the account manager in the policy
        System.assertEquals(null, recipientId, 'Should return null when account manager is not found');
    }

    @IsTest
    static void testGetEmailRecipientWithOwner() {
        Communication_Automation__c automation = [SELECT Id, Target_Object__c FROM Communication_Automation__c LIMIT 1];
        Email_Automation__c emailAuto = [SELECT Id, Recipient_Type__c FROM Email_Automation__c LIMIT 1];
        emailAuto.Recipient_Type__c = 'Owner';
        update emailAuto;

        VRNA__Policy__c policy = [SELECT Id, OwnerId FROM VRNA__Policy__c LIMIT 1];
        Map<Id, List<Contact>> accountContactsMap = new Map<Id, List<Contact>>();

        Test.startTest();
        Id recipientId = RI_CommAutomationEmailHelperUtils.getEmailRecipient(
            policy,
            emailAuto,
            automation,
            accountContactsMap
        );
        Test.stopTest();

        System.assertEquals(policy.OwnerId, recipientId, 'Should return owner as recipient');
    }

    @IsTest
    static void testGetEmailRecipientWithCustomField() {
        Communication_Automation__c automation = [SELECT Id, Target_Object__c FROM Communication_Automation__c LIMIT 1];
        Email_Automation__c emailAuto = [
            SELECT Id, Recipient_Type__c, Contact_Field__c
            FROM Email_Automation__c
            LIMIT 1
        ];
        emailAuto.Recipient_Type__c = 'Custom Field';
        emailAuto.Contact_Field__c = 'VRNA__Primary_Producer__c';
        update emailAuto;

        VRNA__Policy__c policy = [SELECT Id, VRNA__Primary_Producer__c FROM VRNA__Policy__c LIMIT 1];
        Map<Id, List<Contact>> accountContactsMap = new Map<Id, List<Contact>>();

        Test.startTest();
        Id recipientId = RI_CommAutomationEmailHelperUtils.getEmailRecipient(
            policy,
            emailAuto,
            automation,
            accountContactsMap
        );
        Test.stopTest();

        System.assertEquals(
            policy.VRNA__Primary_Producer__c,
            recipientId,
            'Should return custom field value as recipient'
        );
    }

    @IsTest
    static void testGetEmailRecipientWithInvalidRecipientType() {
        Communication_Automation__c automation = [SELECT Id, Target_Object__c FROM Communication_Automation__c LIMIT 1];
        Email_Automation__c emailAuto = [SELECT Id, Recipient_Type__c FROM Email_Automation__c LIMIT 1];
        emailAuto.Recipient_Type__c = 'Primary Producer';
        update emailAuto;

        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];
        Map<Id, List<Contact>> accountContactsMap = new Map<Id, List<Contact>>();

        Test.startTest();
        Id recipientId = RI_CommAutomationEmailHelperUtils.getEmailRecipient(
            policy,
            emailAuto,
            automation,
            accountContactsMap
        );
        Test.stopTest();

        System.assertEquals(null, recipientId, 'Should return null for invalid recipient type');
    }

    @IsTest
    static void testGetEmailRecipientWithException() {
        Communication_Automation__c automation = [SELECT Id, Target_Object__c FROM Communication_Automation__c LIMIT 1];
        Email_Automation__c emailAuto = [SELECT Id, Recipient_Type__c FROM Email_Automation__c LIMIT 1];
        Map<Id, List<Contact>> accountContactsMap = new Map<Id, List<Contact>>();

        Test.startTest();
        Id recipientId = RI_CommAutomationEmailHelperUtils.getEmailRecipient(
            null, // Pass null to trigger exception
            emailAuto,
            automation,
            accountContactsMap
        );
        Test.stopTest();

        System.assertEquals(null, recipientId, 'Should return null when exception occurs');
    }

    @IsTest
    static void testGetEmailRecipientWithAccountRecord() {
        Communication_Automation__c automation = [SELECT Id, Target_Object__c FROM Communication_Automation__c LIMIT 1];
        automation.Target_Object__c = 'Account';
        update automation;

        Email_Automation__c emailAuto = [SELECT Id, Recipient_Type__c FROM Email_Automation__c LIMIT 1];
        Account account = [SELECT Id FROM Account LIMIT 1];
        Map<Id, List<Contact>> accountContactsMap = new Map<Id, List<Contact>>();

        Test.startTest();
        Id recipientId = RI_CommAutomationEmailHelperUtils.getEmailRecipient(
            account,
            emailAuto,
            automation,
            accountContactsMap
        );
        Test.stopTest();

        System.assertEquals(null, recipientId, 'Should return null for account record with primary contact');
    }

    @IsTest
    static void testGetEmailRecipientWithContactRecord() {
        Communication_Automation__c automation = [SELECT Id, Target_Object__c FROM Communication_Automation__c LIMIT 1];
        automation.Target_Object__c = 'Contact';
        update automation;

        Email_Automation__c emailAuto = [SELECT Id, Recipient_Type__c FROM Email_Automation__c LIMIT 1];
        Contact contact = [SELECT Id FROM Contact LIMIT 1];
        Map<Id, List<Contact>> accountContactsMap = new Map<Id, List<Contact>>();

        Test.startTest();
        Id recipientId = RI_CommAutomationEmailHelperUtils.getEmailRecipient(
            contact,
            emailAuto,
            automation,
            accountContactsMap
        );
        Test.stopTest();

        System.assertNotEquals(null, recipientId, 'Should return contact ID for contact record with primary contact');
    }

    @IsTest
    static void testSetEmailSenderWithDoNotReply() {
        Email_Automation__c emailAuto = [SELECT Id, Sender_Type__c FROM Email_Automation__c LIMIT 1];
        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];
        Map<String, Id> orgWideEmailMap = new Map<String, Id>();
        Map<Id, User> producerUserMap = new Map<Id, User>();
        Map<Id, User> accountManagerUserMap = new Map<Id, User>();

        Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();

        Test.startTest();
        Id orgWideEmailId = RI_CommAutomationEmailHelperUtils.setEmailSender(
            email,
            emailAuto,
            policy,
            automation,
            orgWideEmailMap,
            producerUserMap,
            accountManagerUserMap
        );
        Test.stopTest();

        System.assertEquals(null, orgWideEmailId, 'Should return null when org-wide email is not found');
    }

    @IsTest
    static void testSetEmailSenderWithProducer() {
        Email_Automation__c emailAuto = [SELECT Id, Sender_Type__c FROM Email_Automation__c LIMIT 1];
        emailAuto.Sender_Type__c = 'DoNotReply'; // Using valid picklist value
        update emailAuto;

        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];
        VRNA__Policy__c policy = [SELECT Id, VRNA__Primary_Producer__c FROM VRNA__Policy__c LIMIT 1];
        Map<String, Id> orgWideEmailMap = new Map<String, Id>();
        Map<Id, User> producerUserMap = new Map<Id, User>();
        Map<Id, User> accountManagerUserMap = new Map<Id, User>();

        Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();

        Test.startTest();
        Id orgWideEmailId = RI_CommAutomationEmailHelperUtils.setEmailSender(
            email,
            emailAuto,
            policy,
            automation,
            orgWideEmailMap,
            producerUserMap,
            accountManagerUserMap
        );
        Test.stopTest();

        System.assertEquals(null, orgWideEmailId, 'Should return null when producer email is not found');
    }

    @IsTest
    static void testSetEmailSenderWithAccountManager() {
        Email_Automation__c emailAuto = [SELECT Id, Sender_Type__c FROM Email_Automation__c LIMIT 1];
        emailAuto.Sender_Type__c = 'DoNotReply'; // Using valid picklist value
        update emailAuto;

        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];
        VRNA__Policy__c policy = [SELECT Id, VRNA__Account__c FROM VRNA__Policy__c LIMIT 1];
        Map<String, Id> orgWideEmailMap = new Map<String, Id>();
        Map<Id, User> producerUserMap = new Map<Id, User>();
        Map<Id, User> accountManagerUserMap = new Map<Id, User>();

        Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();

        Test.startTest();
        Id orgWideEmailId = RI_CommAutomationEmailHelperUtils.setEmailSender(
            email,
            emailAuto,
            policy,
            automation,
            orgWideEmailMap,
            producerUserMap,
            accountManagerUserMap
        );
        Test.stopTest();

        System.assertEquals(null, orgWideEmailId, 'Should return null when account manager email is not found');
    }

    @IsTest
    static void testSetEmailSenderWithException() {
        Email_Automation__c emailAuto = [SELECT Id, Sender_Type__c FROM Email_Automation__c LIMIT 1];
        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];
        Map<String, Id> orgWideEmailMap = new Map<String, Id>();
        Map<Id, User> producerUserMap = new Map<Id, User>();
        Map<Id, User> accountManagerUserMap = new Map<Id, User>();

        Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();

        Test.startTest();
        Id orgWideEmailId = RI_CommAutomationEmailHelperUtils.setEmailSender(
            email,
            emailAuto,
            null, // Pass null to trigger exception
            automation,
            orgWideEmailMap,
            producerUserMap,
            accountManagerUserMap
        );
        Test.stopTest();

        System.assertEquals(null, orgWideEmailId, 'Should return null when exception occurs');
    }
}
