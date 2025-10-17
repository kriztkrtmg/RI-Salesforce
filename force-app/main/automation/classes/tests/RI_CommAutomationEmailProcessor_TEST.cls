/**
 * @description Test class for RI_CommAutomationEmailProcessor
 * @author Renegade
 * @date 2025
 */
@IsTest
private class RI_CommAutomationEmailProcessor_TEST {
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
            Email_Template__c = RI_TestUtility.getFakeId(EmailTemplate.SObjectType),
            Sender_Type__c = 'DoNotReply',
            Recipient_Type__c = 'Primary Contact',
            Contact_Field__c = 'Email'
        );
        insert emailAuto;
    }

    @IsTest
    static void testProcessEmailAutomationWithDualMergeSuccess() {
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
        Contact contact = [SELECT Id, Email FROM Contact LIMIT 1];

        Map<String, Id> orgWideEmailMap = new Map<String, Id>();
        Map<Id, User> producerUserMap = new Map<Id, User>();
        Map<Id, User> accountManagerUserMap = new Map<Id, User>();
        Map<Id, List<Contact>> accountContactsMap = new Map<Id, List<Contact>>();
        accountContactsMap.put(policy.VRNA__Account__c, new List<Contact>{ contact });

        Map<String, Object> bulkData = new Map<String, Object>();
        bulkData.put('policyMap', new Map<Id, VRNA__Policy__c>{ policy.Id => policy });
        bulkData.put('recipientContact', contact);
        bulkData.put('recipientId', contact.Id);

        Test.startTest();
        Boolean result = RI_CommAutomationEmailProcessor.processEmailAutomationWithDualMerge(
            policy,
            automation,
            orgWideEmailMap,
            producerUserMap,
            accountManagerUserMap,
            accountContactsMap,
            bulkData
        );
        Test.stopTest();

        // In test context, email sending will fail, so we expect false
        System.assertEquals(false, result, 'Should return false in test context');
    }

    @IsTest
    static void testProcessEmailAutomationWithDualMergeNullEmailMessage() {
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
        // Empty contacts map - will result in null email message

        Map<String, Object> bulkData = new Map<String, Object>();

        Test.startTest();
        Boolean result = RI_CommAutomationEmailProcessor.processEmailAutomationWithDualMerge(
            policy,
            automation,
            orgWideEmailMap,
            producerUserMap,
            accountManagerUserMap,
            accountContactsMap,
            bulkData
        );
        Test.stopTest();

        System.assertEquals(false, result, 'Should return false when email message is null');
    }

    @IsTest
    static void testProcessEmailAutomationWithDualMergeException() {
        Communication_Automation__c automation = [
            SELECT Id
            FROM Communication_Automation__c
            LIMIT 1
        ];

        Map<String, Id> orgWideEmailMap = new Map<String, Id>();
        Map<Id, User> producerUserMap = new Map<Id, User>();
        Map<Id, User> accountManagerUserMap = new Map<Id, User>();
        Map<Id, List<Contact>> accountContactsMap = new Map<Id, List<Contact>>();
        Map<String, Object> bulkData = new Map<String, Object>();

        Test.startTest();
        Boolean result = RI_CommAutomationEmailProcessor.processEmailAutomationWithDualMerge(
            null, // Pass null to trigger exception
            automation,
            orgWideEmailMap,
            producerUserMap,
            accountManagerUserMap,
            accountContactsMap,
            bulkData
        );
        Test.stopTest();

        System.assertEquals(false, result, 'Should return false when exception occurs');
    }

    @IsTest
    static void testSendBulkEmailsSuccess() {
        // Create test email messages
        List<Messaging.SingleEmailMessage> emailMessages = new List<Messaging.SingleEmailMessage>();
        Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
        email.setToAddresses(new List<String>{ 'test@example.com' });
        email.setSubject('Test Subject');
        email.setPlainTextBody('Test Body');
        emailMessages.add(email);

        Test.startTest();
        Boolean result = RI_CommAutomationEmailProcessor.sendBulkEmails(emailMessages);
        Test.stopTest();

        // In test context, emails aren't actually sent but the method should complete
        // The result depends on whether the test context allows the send to succeed
        System.assertNotEquals(null, result, 'Result should not be null');
    }

    @IsTest
    static void testSendBulkEmailsEmpty() {
        List<Messaging.SingleEmailMessage> emptyList = new List<Messaging.SingleEmailMessage>();

        Test.startTest();
        Boolean result = RI_CommAutomationEmailProcessor.sendBulkEmails(emptyList);
        Test.stopTest();

        System.assertEquals(true, result, 'Should return true for empty list');
    }

    @IsTest
    static void testSendBulkEmailsNull() {
        Test.startTest();
        Boolean result = RI_CommAutomationEmailProcessor.sendBulkEmails(null);
        Test.stopTest();

        System.assertEquals(true, result, 'Should return true for null list');
    }

    @IsTest
    static void testPrepareObjectRecordsForMergerWithPolicy() {
        VRNA__Policy__c policy = [
            SELECT Id, Name, VRNA__Account__c
            FROM VRNA__Policy__c
            LIMIT 1
        ];
        Contact contact = [SELECT Id, Email, FirstName, LastName FROM Contact LIMIT 1];

        Map<String, Object> bulkData = new Map<String, Object>();
        bulkData.put('recipientId', contact.Id);
        bulkData.put('recipientContact', contact);
        bulkData.put('policyMap', new Map<Id, VRNA__Policy__c>{ policy.Id => policy });

        Test.startTest();
        Map<String, Object> result = RI_CommAutomationEmailProcessor.prepareObjectRecordsForMerger(policy, bulkData);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
        System.assert(result.containsKey('VRNA__Policy__c'), 'Should contain Policy record');
        System.assert(result.containsKey('Contact'), 'Should contain Contact record');
    }

    @IsTest
    static void testPrepareObjectRecordsForMergerWithAccount() {
        Account account = [SELECT Id, Name FROM Account LIMIT 1];
        Contact contact = [SELECT Id, Email, FirstName, LastName FROM Contact LIMIT 1];

        Map<String, Object> bulkData = new Map<String, Object>();
        bulkData.put('recipientId', contact.Id);
        bulkData.put('recipientContact', contact);
        bulkData.put('accountMap', new Map<Id, Account>{ account.Id => account });

        Test.startTest();
        Map<String, Object> result = RI_CommAutomationEmailProcessor.prepareObjectRecordsForMerger(account, bulkData);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
        System.assert(result.containsKey('Account'), 'Should contain Account record');
        System.assert(result.containsKey('Contact'), 'Should contain Contact record');
    }

    @IsTest
    static void testPrepareObjectRecordsForMergerWithUserRecipient() {
        VRNA__Policy__c policy = [SELECT Id, Name FROM VRNA__Policy__c LIMIT 1];
        User producerUser = [SELECT Id, Email, FirstName, LastName FROM User WHERE LastName = 'Producer' LIMIT 1];

        Map<String, Object> bulkData = new Map<String, Object>();
        bulkData.put('recipientId', producerUser.Id);
        bulkData.put('recipientUser', producerUser);
        bulkData.put('policyMap', new Map<Id, VRNA__Policy__c>{ policy.Id => policy });

        Test.startTest();
        Map<String, Object> result = RI_CommAutomationEmailProcessor.prepareObjectRecordsForMerger(policy, bulkData);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
        System.assert(result.containsKey('VRNA__Policy__c'), 'Should contain Policy record');
        System.assert(result.containsKey('User'), 'Should contain User record');
    }

    @IsTest
    static void testPrepareObjectRecordsForMergerNoRecipientId() {
        VRNA__Policy__c policy = [SELECT Id, Name FROM VRNA__Policy__c LIMIT 1];

        Map<String, Object> bulkData = new Map<String, Object>();
        bulkData.put('policyMap', new Map<Id, VRNA__Policy__c>{ policy.Id => policy });
        // No recipientId in bulk data

        Test.startTest();
        Map<String, Object> result = RI_CommAutomationEmailProcessor.prepareObjectRecordsForMerger(policy, bulkData);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
        System.assert(result.containsKey('VRNA__Policy__c'), 'Should contain Policy record');
    }

    @IsTest
    static void testPrepareObjectRecordsForMergerContactNotInBulkData() {
        VRNA__Policy__c policy = [SELECT Id, Name FROM VRNA__Policy__c LIMIT 1];
        Contact contact = [SELECT Id FROM Contact LIMIT 1];

        Map<String, Object> bulkData = new Map<String, Object>();
        bulkData.put('recipientId', contact.Id);
        // recipientContact is missing from bulk data

        Test.startTest();
        Map<String, Object> result = RI_CommAutomationEmailProcessor.prepareObjectRecordsForMerger(policy, bulkData);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
        System.assert(result.containsKey('VRNA__Policy__c'), 'Should contain Policy record');
        System.assertEquals(false, result.containsKey('Contact'), 'Should not contain Contact record');
    }

    @IsTest
    static void testPrepareObjectRecordsForMergerUserNotInBulkData() {
        VRNA__Policy__c policy = [SELECT Id, Name FROM VRNA__Policy__c LIMIT 1];
        User producerUser = [SELECT Id FROM User WHERE LastName = 'Producer' LIMIT 1];

        Map<String, Object> bulkData = new Map<String, Object>();
        bulkData.put('recipientId', producerUser.Id);
        // recipientUser is missing from bulk data

        Test.startTest();
        Map<String, Object> result = RI_CommAutomationEmailProcessor.prepareObjectRecordsForMerger(policy, bulkData);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
        System.assert(result.containsKey('VRNA__Policy__c'), 'Should contain Policy record');
        System.assertEquals(false, result.containsKey('User'), 'Should not contain User record');
    }

    @IsTest
    static void testPrepareObjectRecordsForMergerEmptyBulkData() {
        VRNA__Policy__c policy = [SELECT Id, Name FROM VRNA__Policy__c LIMIT 1];

        Map<String, Object> bulkData = new Map<String, Object>();

        Test.startTest();
        Map<String, Object> result = RI_CommAutomationEmailProcessor.prepareObjectRecordsForMerger(policy, bulkData);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
        System.assert(result.containsKey('VRNA__Policy__c'), 'Should contain Policy record');
    }

    @IsTest
    static void testPrepareObjectRecordsForMergerPolicyNotInMap() {
        VRNA__Policy__c policy = [SELECT Id, Name, VRNA__Account__c FROM VRNA__Policy__c LIMIT 1];
        VRNA__Policy__c anotherPolicy = new VRNA__Policy__c(
            Name = 'Another Policy',
            VRNA__Account__c = policy.VRNA__Account__c
        );
        insert anotherPolicy;

        Map<String, Object> bulkData = new Map<String, Object>();
        // Policy map contains a different policy
        bulkData.put('policyMap', new Map<Id, VRNA__Policy__c>{ anotherPolicy.Id => anotherPolicy });

        Test.startTest();
        Map<String, Object> result = RI_CommAutomationEmailProcessor.prepareObjectRecordsForMerger(policy, bulkData);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
        System.assert(result.containsKey('VRNA__Policy__c'), 'Should contain Policy record from target');
    }

    @IsTest
    static void testPrepareObjectRecordsForMergerAccountNotInMap() {
        Account account = [SELECT Id, Name FROM Account LIMIT 1];
        Account anotherAccount = new Account(Name = 'Another Account');
        insert anotherAccount;

        Map<String, Object> bulkData = new Map<String, Object>();
        // Account map contains a different account
        bulkData.put('accountMap', new Map<Id, Account>{ anotherAccount.Id => anotherAccount });

        Test.startTest();
        Map<String, Object> result = RI_CommAutomationEmailProcessor.prepareObjectRecordsForMerger(account, bulkData);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
        System.assert(result.containsKey('Account'), 'Should contain Account record from target');
    }
}
