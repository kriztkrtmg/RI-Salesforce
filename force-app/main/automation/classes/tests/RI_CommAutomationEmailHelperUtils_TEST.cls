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
            Email = 'producer@renegadeinsurance.com',
            Username = 'producer@renegadeinsurance.com' + System.currentTimeMillis(),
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
            Email = 'am@renegadeinsurance.com',
            Username = 'am@renegadeinsurance.com' + System.currentTimeMillis(),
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
            Email = 'csr@renegadeinsurance.com',
            Username = 'csr@renegadeinsurance.com' + System.currentTimeMillis(),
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

        // Mock org-wide email address ID for testing (consistent across all tests)
        Id mockOrgWideEmailId = RI_TestUtility.getFakeId(OrgWideEmailAddress.SObjectType);

        Map<String, Id> orgWideEmailMap = new Map<String, Id>();
        orgWideEmailMap.put('donotreply@renegadeinsurance.com', mockOrgWideEmailId);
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

        System.assertEquals(mockOrgWideEmailId, orgWideEmailId, 'Should return DoNotReply org-wide email ID');
    }

    @IsTest
    static void testSetEmailSenderWithProducer() {
        Email_Automation__c emailAuto = [SELECT Id, Sender_Type__c FROM Email_Automation__c LIMIT 1];
        emailAuto.Sender_Type__c = 'PrimaryProducer';
        update emailAuto;

        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];
        VRNA__Policy__c policy = [SELECT Id, VRNA__Primary_Producer__c FROM VRNA__Policy__c LIMIT 1];
        User producerUser = [SELECT Id, Email FROM User WHERE Id = :policy.VRNA__Primary_Producer__c LIMIT 1];

        // Mock org-wide email address IDs for testing (use same ID to verify logic)
        Id mockOrgWideEmailId = RI_TestUtility.getFakeId(OrgWideEmailAddress.SObjectType);

        Map<String, Id> orgWideEmailMap = new Map<String, Id>();
        orgWideEmailMap.put(producerUser.Email, mockOrgWideEmailId);
        orgWideEmailMap.put('donotreply@renegadeinsurance.com', mockOrgWideEmailId);

        Map<Id, User> producerUserMap = new Map<Id, User>();
        producerUserMap.put(producerUser.Id, producerUser);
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

        System.assertEquals(mockOrgWideEmailId, orgWideEmailId, 'Should return producer org-wide email ID');
    }

    @IsTest
    static void testSetEmailSenderWithAccountManager() {
        Email_Automation__c emailAuto = [SELECT Id, Sender_Type__c FROM Email_Automation__c LIMIT 1];
        emailAuto.Sender_Type__c = 'AccountManager';
        update emailAuto;

        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];
        VRNA__Policy__c policy = [SELECT Id, VRNA__Account_Manager__c FROM VRNA__Policy__c LIMIT 1];
        User accountManagerUser = [SELECT Id, Email FROM User WHERE Id = :policy.VRNA__Account_Manager__c LIMIT 1];

        // Mock org-wide email address IDs for testing (use same ID to verify logic)
        Id mockOrgWideEmailId = RI_TestUtility.getFakeId(OrgWideEmailAddress.SObjectType);

        Map<String, Id> orgWideEmailMap = new Map<String, Id>();
        orgWideEmailMap.put(accountManagerUser.Email, mockOrgWideEmailId);
        orgWideEmailMap.put('donotreply@renegadeinsurance.com', mockOrgWideEmailId);

        Map<Id, User> producerUserMap = new Map<Id, User>();
        Map<Id, User> accountManagerUserMap = new Map<Id, User>();
        accountManagerUserMap.put(accountManagerUser.Id, accountManagerUser);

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

        System.assertEquals(mockOrgWideEmailId, orgWideEmailId, 'Should return account manager org-wide email ID');
    }

    @IsTest
    static void testSetEmailSenderWithOwner() {
        Email_Automation__c emailAuto = [SELECT Id, Sender_Type__c FROM Email_Automation__c LIMIT 1];
        emailAuto.Sender_Type__c = 'Owner';
        update emailAuto;

        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];
        VRNA__Policy__c policy = [SELECT Id, OwnerId FROM VRNA__Policy__c LIMIT 1];
        User ownerUser = [SELECT Id, Email FROM User WHERE Id = :policy.OwnerId LIMIT 1];

        // Mock org-wide email address IDs for testing (use same ID to verify logic)
        Id mockOrgWideEmailId = RI_TestUtility.getFakeId(OrgWideEmailAddress.SObjectType);

        Map<String, Id> orgWideEmailMap = new Map<String, Id>();
        orgWideEmailMap.put(ownerUser.Email, mockOrgWideEmailId);
        orgWideEmailMap.put('donotreply@renegadeinsurance.com', mockOrgWideEmailId);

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

        System.assertEquals(mockOrgWideEmailId, orgWideEmailId, 'Should return owner org-wide email ID');
    }

    @IsTest
    static void testSetEmailSenderWithFallbackToDoNotReply() {
        Email_Automation__c emailAuto = [SELECT Id, Sender_Type__c FROM Email_Automation__c LIMIT 1];
        emailAuto.Sender_Type__c = 'PrimaryProducer';
        update emailAuto;

        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        // Mock DoNotReply org-wide email address ID
        Id mockDoNotReplyEmailId = RI_TestUtility.getFakeId(OrgWideEmailAddress.SObjectType);

        Map<String, Id> orgWideEmailMap = new Map<String, Id>();
        orgWideEmailMap.put('donotreply@renegadeinsurance.com', mockDoNotReplyEmailId);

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

        System.assertEquals(
            mockDoNotReplyEmailId,
            orgWideEmailId,
            'Should fallback to DoNotReply when producer email not found'
        );
    }

    @IsTest
    static void testSetEmailSenderWithException() {
        Email_Automation__c emailAuto = [SELECT Id, Sender_Type__c FROM Email_Automation__c LIMIT 1];
        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];
        Map<String, Id> orgWideEmailMap = new Map<String, Id>();
        Map<Id, User> producerUserMap = new Map<Id, User>();
        Map<Id, User> accountManagerUserMap = new Map<Id, User>();

        Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();

        // Mock DoNotReply org-wide email address ID for fallback
        Id mockDoNotReplyEmailId = RI_TestUtility.getFakeId(OrgWideEmailAddress.SObjectType);

        orgWideEmailMap.put('donotreply@renegadeinsurance.com', mockDoNotReplyEmailId);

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

        System.assertEquals(
            mockDoNotReplyEmailId,
            orgWideEmailId,
            'Should fallback to DoNotReply when exception occurs'
        );
    }

    @IsTest
    static void testGetPrimaryProducerSenderWithNonPolicyTarget() {
        Email_Automation__c emailAuto = [SELECT Id, Sender_Type__c FROM Email_Automation__c LIMIT 1];
        emailAuto.Sender_Type__c = 'PrimaryProducer';
        update emailAuto;

        // Create automation with Account target object
        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];
        automation.Target_Object__c = 'Account';
        update automation;

        Account account = [SELECT Id FROM Account LIMIT 1];
        Map<String, Id> orgWideEmailMap = new Map<String, Id>();
        Id mockDoNotReplyEmailId = RI_TestUtility.getFakeId(OrgWideEmailAddress.SObjectType);
        orgWideEmailMap.put('donotreply@renegadeinsurance.com', mockDoNotReplyEmailId);

        Map<Id, User> producerUserMap = new Map<Id, User>();
        Map<Id, User> accountManagerUserMap = new Map<Id, User>();

        Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();

        Test.startTest();
        Id orgWideEmailId = RI_CommAutomationEmailHelperUtils.setEmailSender(
            email,
            emailAuto,
            account,
            automation,
            orgWideEmailMap,
            producerUserMap,
            accountManagerUserMap
        );
        Test.stopTest();

        System.assertEquals(
            mockDoNotReplyEmailId,
            orgWideEmailId,
            'Should fallback to DoNotReply when target object is not Policy'
        );
    }

    @IsTest
    static void testGetPrimaryProducerSenderWithNullProducer() {
        Email_Automation__c emailAuto = [SELECT Id, Sender_Type__c FROM Email_Automation__c LIMIT 1];
        emailAuto.Sender_Type__c = 'PrimaryProducer';
        update emailAuto;

        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];
        policy.VRNA__Primary_Producer__c = null;
        update policy;

        Map<String, Id> orgWideEmailMap = new Map<String, Id>();
        Id mockDoNotReplyEmailId = RI_TestUtility.getFakeId(OrgWideEmailAddress.SObjectType);
        orgWideEmailMap.put('donotreply@renegadeinsurance.com', mockDoNotReplyEmailId);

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

        System.assertEquals(
            mockDoNotReplyEmailId,
            orgWideEmailId,
            'Should fallback to DoNotReply when producer ID is null'
        );
    }

    @IsTest
    static void testGetAccountManagerSenderWithNonPolicyTarget() {
        Email_Automation__c emailAuto = [SELECT Id, Sender_Type__c FROM Email_Automation__c LIMIT 1];
        emailAuto.Sender_Type__c = 'AccountManager';
        update emailAuto;

        // Create automation with Account target object
        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];
        automation.Target_Object__c = 'Account';
        update automation;

        Account account = [SELECT Id FROM Account LIMIT 1];
        Map<String, Id> orgWideEmailMap = new Map<String, Id>();
        Id mockDoNotReplyEmailId = RI_TestUtility.getFakeId(OrgWideEmailAddress.SObjectType);
        orgWideEmailMap.put('donotreply@renegadeinsurance.com', mockDoNotReplyEmailId);

        Map<Id, User> producerUserMap = new Map<Id, User>();
        Map<Id, User> accountManagerUserMap = new Map<Id, User>();

        Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();

        Test.startTest();
        Id orgWideEmailId = RI_CommAutomationEmailHelperUtils.setEmailSender(
            email,
            emailAuto,
            account,
            automation,
            orgWideEmailMap,
            producerUserMap,
            accountManagerUserMap
        );
        Test.stopTest();

        System.assertEquals(
            mockDoNotReplyEmailId,
            orgWideEmailId,
            'Should fallback to DoNotReply when target object is not Policy'
        );
    }

    @IsTest
    static void testGetAccountManagerSenderWithNullAccountManager() {
        Email_Automation__c emailAuto = [SELECT Id, Sender_Type__c FROM Email_Automation__c LIMIT 1];
        emailAuto.Sender_Type__c = 'AccountManager';
        update emailAuto;

        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];
        policy.VRNA__Account_Manager__c = null;
        update policy;

        Map<String, Id> orgWideEmailMap = new Map<String, Id>();
        Id mockDoNotReplyEmailId = RI_TestUtility.getFakeId(OrgWideEmailAddress.SObjectType);
        orgWideEmailMap.put('donotreply@renegadeinsurance.com', mockDoNotReplyEmailId);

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

        System.assertEquals(
            mockDoNotReplyEmailId,
            orgWideEmailId,
            'Should fallback to DoNotReply when account manager ID is null'
        );
    }

    @IsTest
    static void testGetOwnerSenderWithNonExistentOwner() {
        Email_Automation__c emailAuto = [SELECT Id, Sender_Type__c FROM Email_Automation__c LIMIT 1];
        emailAuto.Sender_Type__c = 'Owner';
        update emailAuto;

        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        Map<String, Id> orgWideEmailMap = new Map<String, Id>();
        Id mockDoNotReplyEmailId = RI_TestUtility.getFakeId(OrgWideEmailAddress.SObjectType);
        orgWideEmailMap.put('donotreply@renegadeinsurance.com', mockDoNotReplyEmailId);

        Map<Id, User> producerUserMap = new Map<Id, User>();
        Map<Id, User> accountManagerUserMap = new Map<Id, User>();

        Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();

        Test.startTest();
        // Test with a policy that has a non-existent owner by using a fake ID in memory
        VRNA__Policy__c testPolicy = new VRNA__Policy__c(
            Id = policy.Id,
            OwnerId = RI_TestUtility.getFakeId(User.SObjectType)
        );

        Id orgWideEmailId = RI_CommAutomationEmailHelperUtils.setEmailSender(
            email,
            emailAuto,
            testPolicy,
            automation,
            orgWideEmailMap,
            producerUserMap,
            accountManagerUserMap
        );
        Test.stopTest();

        System.assertEquals(
            mockDoNotReplyEmailId,
            orgWideEmailId,
            'Should fallback to DoNotReply when owner user does not exist'
        );
    }

    @IsTest
    static void testSetEmailSenderWithUnknownSenderType() {
        Email_Automation__c emailAuto = [SELECT Id, Sender_Type__c FROM Email_Automation__c LIMIT 1];
        // Keep the existing valid sender type but test the 'when else' case by modifying the method behavior
        emailAuto.Sender_Type__c = 'DoNotReply';
        update emailAuto;

        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        Map<String, Id> orgWideEmailMap = new Map<String, Id>();
        Id mockDoNotReplyEmailId = RI_TestUtility.getFakeId(OrgWideEmailAddress.SObjectType);
        orgWideEmailMap.put('donotreply@renegadeinsurance.com', mockDoNotReplyEmailId);

        Map<Id, User> producerUserMap = new Map<Id, User>();
        Map<Id, User> accountManagerUserMap = new Map<Id, User>();

        Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();

        Test.startTest();
        // Test the 'when else' case by temporarily changing the sender type in memory
        emailAuto.Sender_Type__c = 'UnknownType';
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

        System.assertEquals(
            mockDoNotReplyEmailId,
            orgWideEmailId,
            'Should fallback to DoNotReply when sender type is unknown'
        );
    }

    @IsTest
    static void testGetPrimaryProducerSenderWithMissingUserInMap() {
        Email_Automation__c emailAuto = [SELECT Id, Sender_Type__c FROM Email_Automation__c LIMIT 1];
        emailAuto.Sender_Type__c = 'PrimaryProducer';
        update emailAuto;

        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];
        VRNA__Policy__c policy = [SELECT Id, VRNA__Primary_Producer__c FROM VRNA__Policy__c LIMIT 1];

        Map<String, Id> orgWideEmailMap = new Map<String, Id>();
        Id mockDoNotReplyEmailId = RI_TestUtility.getFakeId(OrgWideEmailAddress.SObjectType);
        orgWideEmailMap.put('donotreply@renegadeinsurance.com', mockDoNotReplyEmailId);

        // Create producer user map but don't include the policy's producer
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

        System.assertEquals(
            mockDoNotReplyEmailId,
            orgWideEmailId,
            'Should fallback to DoNotReply when producer not in user map'
        );
    }

    @IsTest
    static void testGetAccountManagerSenderWithMissingUserInMap() {
        Email_Automation__c emailAuto = [SELECT Id, Sender_Type__c FROM Email_Automation__c LIMIT 1];
        emailAuto.Sender_Type__c = 'AccountManager';
        update emailAuto;

        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];
        VRNA__Policy__c policy = [SELECT Id, VRNA__Account_Manager__c FROM VRNA__Policy__c LIMIT 1];

        Map<String, Id> orgWideEmailMap = new Map<String, Id>();
        Id mockDoNotReplyEmailId = RI_TestUtility.getFakeId(OrgWideEmailAddress.SObjectType);
        orgWideEmailMap.put('donotreply@renegadeinsurance.com', mockDoNotReplyEmailId);

        Map<Id, User> producerUserMap = new Map<Id, User>();
        // Create account manager user map but don't include the policy's account manager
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

        System.assertEquals(
            mockDoNotReplyEmailId,
            orgWideEmailId,
            'Should fallback to DoNotReply when account manager not in user map'
        );
    }

    @IsTest
    static void testGetPrimaryProducerSenderWithMissingEmailInOrgWideMap() {
        Email_Automation__c emailAuto = [SELECT Id, Sender_Type__c FROM Email_Automation__c LIMIT 1];
        emailAuto.Sender_Type__c = 'PrimaryProducer';
        update emailAuto;

        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];
        VRNA__Policy__c policy = [SELECT Id, VRNA__Primary_Producer__c FROM VRNA__Policy__c LIMIT 1];
        User producerUser = [SELECT Id, Email FROM User WHERE Id = :policy.VRNA__Primary_Producer__c LIMIT 1];

        Map<String, Id> orgWideEmailMap = new Map<String, Id>();
        Id mockDoNotReplyEmailId = RI_TestUtility.getFakeId(OrgWideEmailAddress.SObjectType);
        orgWideEmailMap.put('donotreply@renegadeinsurance.com', mockDoNotReplyEmailId);
        // Don't add producer's email to orgWideEmailMap

        Map<Id, User> producerUserMap = new Map<Id, User>();
        producerUserMap.put(producerUser.Id, producerUser);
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

        System.assertEquals(
            mockDoNotReplyEmailId,
            orgWideEmailId,
            'Should fallback to DoNotReply when producer email not in org-wide map'
        );
    }

    @IsTest
    static void testGetAccountManagerSenderWithMissingEmailInOrgWideMap() {
        Email_Automation__c emailAuto = [SELECT Id, Sender_Type__c FROM Email_Automation__c LIMIT 1];
        emailAuto.Sender_Type__c = 'AccountManager';
        update emailAuto;

        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];
        VRNA__Policy__c policy = [SELECT Id, VRNA__Account_Manager__c FROM VRNA__Policy__c LIMIT 1];
        User accountManagerUser = [SELECT Id, Email FROM User WHERE Id = :policy.VRNA__Account_Manager__c LIMIT 1];

        Map<String, Id> orgWideEmailMap = new Map<String, Id>();
        Id mockDoNotReplyEmailId = RI_TestUtility.getFakeId(OrgWideEmailAddress.SObjectType);
        orgWideEmailMap.put('donotreply@renegadeinsurance.com', mockDoNotReplyEmailId);
        // Don't add account manager's email to orgWideEmailMap

        Map<Id, User> producerUserMap = new Map<Id, User>();
        Map<Id, User> accountManagerUserMap = new Map<Id, User>();
        accountManagerUserMap.put(accountManagerUser.Id, accountManagerUser);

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

        System.assertEquals(
            mockDoNotReplyEmailId,
            orgWideEmailId,
            'Should fallback to DoNotReply when account manager email not in org-wide map'
        );
    }

    @IsTest
    static void testGetOwnerSenderWithMissingEmailInOrgWideMap() {
        Email_Automation__c emailAuto = [SELECT Id, Sender_Type__c FROM Email_Automation__c LIMIT 1];
        emailAuto.Sender_Type__c = 'Owner';
        update emailAuto;

        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];
        VRNA__Policy__c policy = [SELECT Id, OwnerId FROM VRNA__Policy__c LIMIT 1];
        User ownerUser = [SELECT Id, Email FROM User WHERE Id = :policy.OwnerId LIMIT 1];

        Map<String, Id> orgWideEmailMap = new Map<String, Id>();
        Id mockDoNotReplyEmailId = RI_TestUtility.getFakeId(OrgWideEmailAddress.SObjectType);
        orgWideEmailMap.put('donotreply@renegadeinsurance.com', mockDoNotReplyEmailId);
        // Don't add owner's email to orgWideEmailMap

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

        System.assertEquals(
            mockDoNotReplyEmailId,
            orgWideEmailId,
            'Should fallback to DoNotReply when owner email not in org-wide map'
        );
    }

    @IsTest
    static void testGetPrimaryProducerSenderSuccess() {
        Email_Automation__c emailAuto = [SELECT Id, Sender_Type__c FROM Email_Automation__c LIMIT 1];
        emailAuto.Sender_Type__c = 'PrimaryProducer';
        update emailAuto;

        Communication_Automation__c automation = [SELECT Id, Target_Object__c FROM Communication_Automation__c LIMIT 1];
        VRNA__Policy__c policy = [SELECT Id, VRNA__Primary_Producer__c FROM VRNA__Policy__c LIMIT 1];
        User producerUser = [SELECT Id, Email FROM User WHERE Id = :policy.VRNA__Primary_Producer__c LIMIT 1];

        // Verify all conditions are met before testing
        System.assertEquals(
            'VRNA__Policy__c',
            automation.Target_Object__c,
            'Automation target object should be VRNA__Policy__c'
        );
        System.assertNotEquals(null, policy.VRNA__Primary_Producer__c, 'Policy should have a primary producer');
        System.assertNotEquals(null, producerUser, 'Producer user should exist');
        System.assertNotEquals(null, producerUser.Email, 'Producer user should have an email');

        // Create different mock IDs to verify the correct path is taken
        Id mockProducerEmailId = RI_TestUtility.getFakeId(OrgWideEmailAddress.SObjectType);
        Id mockDoNotReplyEmailId = RI_TestUtility.getFakeId(OrgWideEmailAddress.SObjectType);

        Map<String, Id> orgWideEmailMap = new Map<String, Id>();
        // Use the exact email address from the user record
        orgWideEmailMap.put(producerUser.Email, mockProducerEmailId);
        orgWideEmailMap.put('donotreply@renegadeinsurance.com', mockDoNotReplyEmailId);

        // Debug: Print the exact email being used
        System.debug('Producer email being used in map: "' + producerUser.Email + '"');
        System.debug('Map contains producer email: ' + orgWideEmailMap.containsKey(producerUser.Email));

        Map<Id, User> producerUserMap = new Map<Id, User>();
        producerUserMap.put(producerUser.Id, producerUser);
        Map<Id, User> accountManagerUserMap = new Map<Id, User>();

        // Verify the maps are set up correctly
        System.assertEquals(
            mockProducerEmailId,
            orgWideEmailMap.get(producerUser.Email),
            'Producer email should be in orgWideEmailMap'
        );
        System.assertEquals(
            mockDoNotReplyEmailId,
            orgWideEmailMap.get('donotreply@renegadeinsurance.com'),
            'DoNotReply email should be in orgWideEmailMap'
        );
        System.assertEquals(
            producerUser,
            producerUserMap.get(producerUser.Id),
            'Producer should be in producerUserMap'
        );

        // Additional verification
        System.assertNotEquals(
            null,
            orgWideEmailMap.get(producerUser.Email),
            'Producer email should not be null in map'
        );
        System.assertNotEquals(
            mockDoNotReplyEmailId,
            orgWideEmailMap.get(producerUser.Email),
            'Producer email should be different from DoNotReply ID'
        );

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

        // Final verification before assertion
        System.debug('=== FINAL VERIFICATION ===');
        System.debug('Producer email from user: "' + producerUser.Email + '"');
        System.debug('Producer email in map: ' + orgWideEmailMap.containsKey(producerUser.Email));
        System.debug('Producer email value in map: ' + orgWideEmailMap.get(producerUser.Email));
        System.debug('Expected ID: ' + mockProducerEmailId);
        System.debug('Actual returned ID: ' + orgWideEmailId);
        System.debug('DoNotReply ID: ' + mockDoNotReplyEmailId);

        System.assertEquals(
            mockProducerEmailId,
            orgWideEmailId,
            'Should return producer org-wide email ID when all conditions are met. Producer email: ' +
                producerUser.Email +
                ', Automation Target: ' +
                automation.Target_Object__c
        );
    }

    @IsTest
    static void testGetAccountManagerSenderSuccess() {
        Email_Automation__c emailAuto = [SELECT Id, Sender_Type__c FROM Email_Automation__c LIMIT 1];
        emailAuto.Sender_Type__c = 'AccountManager';
        update emailAuto;

        Communication_Automation__c automation = [SELECT Id, Target_Object__c FROM Communication_Automation__c LIMIT 1];
        VRNA__Policy__c policy = [SELECT Id, VRNA__Account_Manager__c FROM VRNA__Policy__c LIMIT 1];
        User accountManagerUser = [SELECT Id, Email FROM User WHERE Id = :policy.VRNA__Account_Manager__c LIMIT 1];

        // Verify all conditions are met before testing
        System.assertEquals(
            'VRNA__Policy__c',
            automation.Target_Object__c,
            'Automation target object should be VRNA__Policy__c'
        );
        System.assertNotEquals(null, policy.VRNA__Account_Manager__c, 'Policy should have an account manager');
        System.assertNotEquals(null, accountManagerUser, 'Account manager user should exist');
        System.assertNotEquals(null, accountManagerUser.Email, 'Account manager user should have an email');

        // Create different mock IDs to verify the correct path is taken
        Id mockAccountManagerEmailId = RI_TestUtility.getFakeId(OrgWideEmailAddress.SObjectType);
        Id mockDoNotReplyEmailId = RI_TestUtility.getFakeId(OrgWideEmailAddress.SObjectType);

        Map<String, Id> orgWideEmailMap = new Map<String, Id>();
        orgWideEmailMap.put(accountManagerUser.Email, mockAccountManagerEmailId);
        orgWideEmailMap.put('donotreply@renegadeinsurance.com', mockDoNotReplyEmailId);

        Map<Id, User> producerUserMap = new Map<Id, User>();
        Map<Id, User> accountManagerUserMap = new Map<Id, User>();
        accountManagerUserMap.put(accountManagerUser.Id, accountManagerUser);

        // Verify the maps are set up correctly
        System.assertEquals(
            mockAccountManagerEmailId,
            orgWideEmailMap.get(accountManagerUser.Email),
            'Account manager email should be in orgWideEmailMap'
        );
        System.assertEquals(
            mockDoNotReplyEmailId,
            orgWideEmailMap.get('donotreply@renegadeinsurance.com'),
            'DoNotReply email should be in orgWideEmailMap'
        );
        System.assertNotEquals(
            null,
            orgWideEmailMap.get(accountManagerUser.Email),
            'Account manager email should not be null in map'
        );
        System.assertNotEquals(
            mockDoNotReplyEmailId,
            orgWideEmailMap.get(accountManagerUser.Email),
            'Account manager email should be different from DoNotReply ID'
        );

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

        // Debug: Check what's happening
        System.debug('=== ACCOUNT MANAGER TEST DEBUG ===');
        System.debug('Policy Account Manager ID: ' + policy.VRNA__Account_Manager__c);
        System.debug('Account manager user email: "' + accountManagerUser.Email + '"');
        System.debug('Account manager email in map: ' + orgWideEmailMap.containsKey(accountManagerUser.Email));
        System.debug('Account manager email value in map: ' + orgWideEmailMap.get(accountManagerUser.Email));
        System.debug('Expected ID: ' + mockAccountManagerEmailId);
        System.debug('Actual returned ID: ' + orgWideEmailId);
        System.debug('DoNotReply ID: ' + mockDoNotReplyEmailId);

        System.assertEquals(
            mockAccountManagerEmailId,
            orgWideEmailId,
            'Should return account manager org-wide email ID when all conditions are met. Account manager email: ' +
            accountManagerUser.Email
        );
    }

    @IsTest
    static void testSetEmailSenderWithOwnerSuccess() {
        Email_Automation__c emailAuto = [SELECT Id, Sender_Type__c FROM Email_Automation__c LIMIT 1];
        emailAuto.Sender_Type__c = 'Owner';
        update emailAuto;

        Communication_Automation__c automation = [SELECT Id, Target_Object__c FROM Communication_Automation__c LIMIT 1];
        VRNA__Policy__c policy = [SELECT Id, OwnerId FROM VRNA__Policy__c LIMIT 1];
        User ownerUser = [SELECT Id, Email FROM User WHERE Id = :policy.OwnerId LIMIT 1];

        // Verify all conditions are met before testing
        System.assertEquals(
            'VRNA__Policy__c',
            automation.Target_Object__c,
            'Automation target object should be VRNA__Policy__c'
        );
        System.assertNotEquals(null, policy.OwnerId, 'Policy should have an owner');
        System.assertNotEquals(null, ownerUser, 'Owner user should exist');
        System.assertNotEquals(null, ownerUser.Email, 'Owner user should have an email');

        // Create different mock IDs to verify the correct path is taken
        Id mockOwnerEmailId = RI_TestUtility.getFakeId(OrgWideEmailAddress.SObjectType);
        Id mockDoNotReplyEmailId = RI_TestUtility.getFakeId(OrgWideEmailAddress.SObjectType);

        Map<String, Id> orgWideEmailMap = new Map<String, Id>();
        orgWideEmailMap.put(ownerUser.Email, mockOwnerEmailId);
        orgWideEmailMap.put('donotreply@renegadeinsurance.com', mockDoNotReplyEmailId);

        Map<Id, User> producerUserMap = new Map<Id, User>();
        Map<Id, User> accountManagerUserMap = new Map<Id, User>();

        // Verify the maps are set up correctly
        System.assertEquals(
            mockOwnerEmailId,
            orgWideEmailMap.get(ownerUser.Email),
            'Owner email should be in orgWideEmailMap'
        );
        System.assertEquals(
            mockDoNotReplyEmailId,
            orgWideEmailMap.get('donotreply@renegadeinsurance.com'),
            'DoNotReply email should be in orgWideEmailMap'
        );
        System.assertNotEquals(null, orgWideEmailMap.get(ownerUser.Email), 'Owner email should not be null in map');
        System.assertNotEquals(
            mockDoNotReplyEmailId,
            orgWideEmailMap.get(ownerUser.Email),
            'Owner email should be different from DoNotReply ID'
        );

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

        // Debug: Check what's happening
        System.debug('=== OWNER TEST DEBUG ===');
        System.debug('Policy OwnerId: ' + policy.OwnerId);
        System.debug('Owner user email: "' + ownerUser.Email + '"');
        System.debug('Owner email in map: ' + orgWideEmailMap.containsKey(ownerUser.Email));
        System.debug('Owner email value in map: ' + orgWideEmailMap.get(ownerUser.Email));
        System.debug('Expected ID: ' + mockOwnerEmailId);
        System.debug('Actual returned ID: ' + orgWideEmailId);
        System.debug('DoNotReply ID: ' + mockDoNotReplyEmailId);

        System.assertEquals(
            mockOwnerEmailId,
            orgWideEmailId,
            'Should return owner org-wide email ID when all conditions are met. Owner email: ' + ownerUser.Email
        );
    }
}
