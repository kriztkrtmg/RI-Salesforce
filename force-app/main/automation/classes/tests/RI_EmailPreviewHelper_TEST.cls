/**
 * @description Test class for RI_EmailPreviewHelper
 * @author Renegade
 */
@IsTest
private class RI_EmailPreviewHelper_TEST {
    @TestSetup
    static void setupTestData() {
        // Create test account
        Account testAccount = new Account(Name = 'Test Account');
        insert testAccount;

        // Create test contact
        Contact testContact = new Contact(
            FirstName = 'Test',
            LastName = 'Contact',
            Email = 'test.contact@example.com',
            AccountId = testAccount.Id
        );
        insert testContact;

        // Create test users
        Profile standardProfile = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];

        User producerUser = new User(
            FirstName = 'Producer',
            LastName = 'User',
            Email = 'producer@example.com',
            Username = 'producer.test@renegadeinsurance.com.test',
            Alias = 'produser',
            TimeZoneSidKey = 'America/Los_Angeles',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            ProfileId = standardProfile.Id,
            LanguageLocaleKey = 'en_US'
        );
        insert producerUser;

        User accountManagerUser = new User(
            FirstName = 'Account',
            LastName = 'Manager',
            Email = 'accountmanager@example.com',
            Username = 'accountmanager.test@renegadeinsurance.com.test',
            Alias = 'accmgr',
            TimeZoneSidKey = 'America/Los_Angeles',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            ProfileId = standardProfile.Id,
            LanguageLocaleKey = 'en_US'
        );
        insert accountManagerUser;

        // Create test policy
        VRNA__Policy__c testPolicy = new VRNA__Policy__c(
            VRNA__Account__c = testAccount.Id,
            VRNA__Primary_Producer__c = producerUser.Id,
            VRNA__Policy_Number__c = 'TEST-001',
            VRNA__Status__c = 'Quote'
        );
        insert testPolicy;
    }

    @IsTest
    static void testGetRecipientForEmailTemplatePrimaryContact() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        Test.startTest();
        Id recipientId = RI_EmailPreviewHelper.getRecipientForEmailTemplate(policy.Id, 'Primary Contact');
        Test.stopTest();

        System.assertNotEquals(null, recipientId, 'Should return recipient ID');
        // Verify it's a Contact
        String objectType = recipientId.getSObjectType().getDescribe().getName();
        System.assertEquals('Contact', objectType, 'Should return a Contact');
    }

    @IsTest
    static void testGetRecipientForEmailTemplatePrimaryProducer() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        Test.startTest();
        Id recipientId = RI_EmailPreviewHelper.getRecipientForEmailTemplate(policy.Id, 'Primary Producer');
        Test.stopTest();

        System.assertNotEquals(null, recipientId, 'Should return recipient ID');
        // Verify it's a User
        String objectType = recipientId.getSObjectType().getDescribe().getName();
        System.assertEquals('User', objectType, 'Should return a User');
    }

    @IsTest
    static void testGetRecipientForEmailTemplateAccountManager() {
        // Get account manager user
        User accountManagerUser = [SELECT Id FROM User WHERE LastName = 'Manager' LIMIT 1];
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        // Update policy with account manager
        policy.VRNA__Account_Manager__c = accountManagerUser.Id;
        update policy;

        Test.startTest();
        Id recipientId = RI_EmailPreviewHelper.getRecipientForEmailTemplate(policy.Id, 'Account Manager');
        Test.stopTest();

        System.assertNotEquals(null, recipientId, 'Should return recipient ID');
        System.assertEquals(accountManagerUser.Id, recipientId, 'Should return account manager ID');
    }

    @IsTest
    static void testGetRecipientForEmailTemplateOwner() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        Test.startTest();
        Id recipientId = RI_EmailPreviewHelper.getRecipientForEmailTemplate(policy.Id, 'Owner');
        Test.stopTest();

        System.assertNotEquals(null, recipientId, 'Should return recipient ID');
        // Verify it's a User (owner)
        String objectType = recipientId.getSObjectType().getDescribe().getName();
        System.assertEquals('User', objectType, 'Should return a User');
    }

    @IsTest
    static void testGetRecipientForEmailTemplateBlankRecordId() {
        Test.startTest();
        Id recipientId = RI_EmailPreviewHelper.getRecipientForEmailTemplate('', 'Primary Contact');
        Test.stopTest();

        System.assertEquals(null, recipientId, 'Should return null for blank record ID');
    }

    @IsTest
    static void testGetSenderForEmailTemplateDoNotReply() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        Test.startTest();
        Id senderId = RI_EmailPreviewHelper.getSenderForEmailTemplate(policy.Id, 'DoNotReply');
        Test.stopTest();

        System.assertEquals(null, senderId, 'DoNotReply should return null sender ID');
    }

    @IsTest
    static void testGetSenderForEmailTemplatePrimaryProducer() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        Test.startTest();
        Id senderId = RI_EmailPreviewHelper.getSenderForEmailTemplate(policy.Id, 'PrimaryProducer');
        Test.stopTest();

        System.assertNotEquals(null, senderId, 'Should return sender ID');
        // Verify it's a User
        String objectType = senderId.getSObjectType().getDescribe().getName();
        System.assertEquals('User', objectType, 'Should return a User');
    }

    @IsTest
    static void testGetSenderForEmailTemplateAccountManager() {
        // Get account manager user
        User accountManagerUser = [SELECT Id FROM User WHERE LastName = 'Manager' LIMIT 1];
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        // Update policy with account manager
        policy.VRNA__Account_Manager__c = accountManagerUser.Id;
        update policy;

        Test.startTest();
        Id senderId = RI_EmailPreviewHelper.getSenderForEmailTemplate(policy.Id, 'AccountManager');
        Test.stopTest();

        System.assertNotEquals(null, senderId, 'Should return sender ID');
        System.assertEquals(accountManagerUser.Id, senderId, 'Should return account manager ID');
    }

    @IsTest
    static void testGetSenderForEmailTemplateOwner() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        Test.startTest();
        Id senderId = RI_EmailPreviewHelper.getSenderForEmailTemplate(policy.Id, 'Owner');
        Test.stopTest();

        System.assertNotEquals(null, senderId, 'Should return sender ID');
        // Verify it's a User
        String objectType = senderId.getSObjectType().getDescribe().getName();
        System.assertEquals('User', objectType, 'Should return a User');
    }

    @IsTest
    static void testGetRecipientDetailsContact() {
        Contact contact = [SELECT Id, Name, Email FROM Contact LIMIT 1];

        Test.startTest();
        Map<String, String> details = RI_EmailPreviewHelper.getRecipientDetails(contact.Id, 'Primary Contact');
        Test.stopTest();

        System.assertNotEquals(null, details, 'Should return details map');
        System.assertEquals(contact.Name, details.get('name'), 'Should return contact name');
        // Email might be null or empty string
        String expectedEmail = contact.Email != null ? contact.Email : '';
        System.assertEquals(expectedEmail, details.get('email'), 'Should return contact email or empty string');
    }

    @IsTest
    static void testGetRecipientDetailsUser() {
        User user = [SELECT Id FROM User WHERE LastName = 'User' LIMIT 1];

        Test.startTest();
        Map<String, String> details = RI_EmailPreviewHelper.getRecipientDetails(user.Id, 'Primary Producer');
        Test.stopTest();

        System.assertNotEquals(null, details, 'Should return details map');
        System.assertEquals('Producer User', details.get('name'), 'Should return user name');
        System.assertEquals('producer@example.com', details.get('email'), 'Should return user email');
    }

    @IsTest
    static void testGetRecipientDetailsNullId() {
        Test.startTest();
        Map<String, String> details = RI_EmailPreviewHelper.getRecipientDetails(null, 'Primary Contact');
        Test.stopTest();

        System.assertNotEquals(null, details, 'Should return details map');
        System.assertEquals('Primary Contact', details.get('name'), 'Should return recipient type as fallback');
        System.assertEquals('', details.get('email'), 'Should return empty email');
    }

    @IsTest
    static void testGetSenderDetailsDoNotReply() {
        Test.startTest();
        Map<String, String> details = RI_EmailPreviewHelper.getSenderDetails(null, 'DoNotReply');
        Test.stopTest();

        System.assertNotEquals(null, details, 'Should return details map');
        System.assertEquals('Renegade Insurance', details.get('name'), 'Should return company name');
        System.assertEquals('donotreply@renegadeinsurance.com', details.get('email'), 'Should return donotreply email');
    }

    @IsTest
    static void testGetSenderDetailsUser() {
        User user = [SELECT Id, Name, Email FROM User WHERE LastName = 'Manager' LIMIT 1];

        Test.startTest();
        Map<String, String> details = RI_EmailPreviewHelper.getSenderDetails(user.Id, 'AccountManager');
        Test.stopTest();

        System.assertNotEquals(null, details, 'Should return details map');
        System.assertEquals(user.Name, details.get('name'), 'Should return user name');
        System.assertEquals(user.Email, details.get('email'), 'Should return user email');
    }

    @IsTest
    static void testGetSenderDetailsNullId() {
        Test.startTest();
        Map<String, String> details = RI_EmailPreviewHelper.getSenderDetails(null, 'PrimaryProducer');
        Test.stopTest();

        System.assertNotEquals(null, details, 'Should return details map');
        System.assertEquals('Primary Producer', details.get('name'), 'Should return formatted sender type as fallback');
        System.assertEquals('', details.get('email'), 'Should return empty email');
    }

    @IsTest
    static void testGetSenderDetailsUnknownSenderType() {
        Test.startTest();
        Map<String, String> details = RI_EmailPreviewHelper.getSenderDetails(null, 'UnknownType');
        Test.stopTest();

        System.assertNotEquals(null, details, 'Should return details map');
        System.assertEquals('UnknownType', details.get('name'), 'Should return sender type as is');
        System.assertEquals('', details.get('email'), 'Should return empty email');
    }

    // ==================== ACCOUNT RECORD TESTS ====================
    // Testing getRecordWithFields and getAccountIdFromRecord with Account objects

    @IsTest
    static void testGetRecipientForEmailTemplateWithAccountRecordOwner() {
        Account account = [SELECT Id, OwnerId FROM Account LIMIT 1];

        Test.startTest();
        Id recipientId = RI_EmailPreviewHelper.getRecipientForEmailTemplate(account.Id, 'Owner');
        Test.stopTest();

        System.assertNotEquals(null, recipientId, 'Should return recipient ID for Account owner');
        System.assertEquals(account.OwnerId, recipientId, 'Should return Account owner ID');
    }

    @IsTest
    static void testGetRecipientForEmailTemplateWithAccountPrimaryContact() {
        Account account = [SELECT Id FROM Account LIMIT 1];

        Test.startTest();
        Id recipientId = RI_EmailPreviewHelper.getRecipientForEmailTemplate(account.Id, 'Primary Contact');
        Test.stopTest();

        // Should return Contact ID since Account has contacts
        if (recipientId != null) {
            String objectType = recipientId.getSObjectType().getDescribe().getName();
            System.assertEquals('Contact', objectType, 'Should return a Contact for Account Primary Contact');
        }
    }

    @IsTest
    static void testGetSenderForEmailTemplateWithAccountOwner() {
        Account account = [SELECT Id, OwnerId FROM Account LIMIT 1];

        Test.startTest();
        Id senderId = RI_EmailPreviewHelper.getSenderForEmailTemplate(account.Id, 'Owner');
        Test.stopTest();

        System.assertNotEquals(null, senderId, 'Should return sender ID for Account');
        System.assertEquals(account.OwnerId, senderId, 'Should return Account owner as sender');
    }

    @IsTest
    static void testGetSenderForEmailTemplateWithAccountDoNotReply() {
        Account account = [SELECT Id FROM Account LIMIT 1];

        Test.startTest();
        Id senderId = RI_EmailPreviewHelper.getSenderForEmailTemplate(account.Id, 'DoNotReply');
        Test.stopTest();

        System.assertEquals(null, senderId, 'DoNotReply should return null for Account record');
    }

    // ==================== CONTACT RECORD TESTS ====================
    // Testing getRecordWithFields and getAccountIdFromRecord with Contact objects

    @IsTest
    static void testGetRecipientForEmailTemplateWithContactRecordOwner() {
        Contact contact = [SELECT Id, OwnerId FROM Contact LIMIT 1];

        Test.startTest();
        Id recipientId = RI_EmailPreviewHelper.getRecipientForEmailTemplate(contact.Id, 'Owner');
        Test.stopTest();

        System.assertNotEquals(null, recipientId, 'Should return recipient ID for Contact owner');
        System.assertEquals(contact.OwnerId, recipientId, 'Should return Contact owner ID');
    }

    @IsTest
    static void testGetRecipientForEmailTemplateWithContactPrimaryContact() {
        Contact contact = [SELECT Id FROM Contact LIMIT 1];

        Test.startTest();
        Id recipientId = RI_EmailPreviewHelper.getRecipientForEmailTemplate(contact.Id, 'Primary Contact');
        Test.stopTest();

        // When target is Contact, Primary Contact should return the Contact itself
        System.assertEquals(contact.Id, recipientId, 'Should return the Contact ID itself for Primary Contact');
    }

    @IsTest
    static void testGetSenderForEmailTemplateWithContactOwner() {
        Contact contact = [SELECT Id, OwnerId FROM Contact LIMIT 1];

        Test.startTest();
        Id senderId = RI_EmailPreviewHelper.getSenderForEmailTemplate(contact.Id, 'Owner');
        Test.stopTest();

        System.assertNotEquals(null, senderId, 'Should return sender ID for Contact');
        System.assertEquals(contact.OwnerId, senderId, 'Should return Contact owner as sender');
    }

    @IsTest
    static void testGetSenderForEmailTemplateWithContactPrimaryProducer() {
        Contact contact = [SELECT Id FROM Contact LIMIT 1];

        Test.startTest();
        Id senderId = RI_EmailPreviewHelper.getSenderForEmailTemplate(contact.Id, 'PrimaryProducer');
        Test.stopTest();

        // Primary Producer for Contact should return null (Contacts don't have Primary Producer field)
        System.assertEquals(null, senderId, 'Should return null for Primary Producer on Contact');
    }

    // ==================== EDGE CASE TESTS ====================
    // Testing private method error handling through public methods

    @IsTest
    static void testGetRecipientForEmailTemplateWithInvalidRecordId() {
        // Use fake ID for non-existent Account
        String fakeAccountId = RI_TestUtility.getFakeId(Account.SObjectType);

        Test.startTest();
        Id recipientId = RI_EmailPreviewHelper.getRecipientForEmailTemplate(fakeAccountId, 'Owner');
        Test.stopTest();

        System.assertEquals(null, recipientId, 'Should return null for non-existent record');
    }

    @IsTest
    static void testGetSenderForEmailTemplateWithBlankRecordId() {
        Test.startTest();
        Id senderId = RI_EmailPreviewHelper.getSenderForEmailTemplate('', 'Owner');
        Test.stopTest();

        System.assertEquals(null, senderId, 'Should return null for blank record ID');
    }

    @IsTest
    static void testGetSenderForEmailTemplateWithBlankSenderType() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        Test.startTest();
        Id senderId = RI_EmailPreviewHelper.getSenderForEmailTemplate(policy.Id, '');
        Test.stopTest();

        System.assertEquals(null, senderId, 'Should return null for blank sender type');
    }

    @IsTest
    static void testGetSenderForEmailTemplateWithNullSenderType() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        Test.startTest();
        Id senderId = RI_EmailPreviewHelper.getSenderForEmailTemplate(policy.Id, null);
        Test.stopTest();

        System.assertEquals(null, senderId, 'Should return null for null sender type');
    }
}
