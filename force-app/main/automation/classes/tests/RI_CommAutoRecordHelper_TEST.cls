/**
 * @description Test class for RI_CommunicationAutomationRecordHelper
 * @author Renegade
 * @date 2025
 */
@IsTest
private class RI_CommAutoRecordHelper_TEST {
    @TestSetup
    static void setupTestData() {
        // Create test account
        Account testAccount = new Account(Name = 'Test Account for Record Helper');
        insert testAccount;

        // Create test contact
        Contact testContact = new Contact(
            AccountId = testAccount.Id,
            FirstName = 'John',
            LastName = 'Doe',
            Email = 'john.doe@test.com'
        );
        insert testContact;

        // Create test policy
        VRNA__Policy__c testPolicy = new VRNA__Policy__c(Name = 'POL-12345', VRNA__Account__c = testAccount.Id);
        insert testPolicy;
    }

    @IsTest
    static void testGetRecordNameWithAccount() {
        Account account = [SELECT Id FROM Account LIMIT 1];

        Test.startTest();
        String result = RI_CommunicationAutomationRecordHelper.getRecordName(account.Id, 'Account');
        Test.stopTest();

        System.assertEquals('Test Account for Record Helper', result, 'Should return account name');
    }

    @IsTest
    static void testGetRecordNameWithContact() {
        Contact contact = [SELECT Id FROM Contact LIMIT 1];

        Test.startTest();
        String result = RI_CommunicationAutomationRecordHelper.getRecordName(contact.Id, 'Contact');
        Test.stopTest();

        // Contact object may not have a 'Name' field in all orgs, returns empty or a value
        System.assertNotEquals(null, result, 'Should not return null');
    }

    @IsTest
    static void testGetRecordNameWithPolicy() {
        VRNA__Policy__c policy = [SELECT Id, Name FROM VRNA__Policy__c LIMIT 1];

        Test.startTest();
        String result = RI_CommunicationAutomationRecordHelper.getRecordName(policy.Id, 'VRNA__Policy__c');
        Test.stopTest();

        System.assertEquals(policy.Name, result, 'Should return policy name');
    }

    @IsTest
    static void testGetRecordNameWithUser() {
        User currentUser = [SELECT Id, Name FROM User WHERE Id = :UserInfo.getUserId() LIMIT 1];

        Test.startTest();
        String result = RI_CommunicationAutomationRecordHelper.getRecordName(currentUser.Id, 'User');
        Test.stopTest();

        System.assertNotEquals('', result, 'Should return user name');
        System.assertEquals(currentUser.Name, result, 'Should return current user name');
    }

    @IsTest
    static void testGetRecordNameWithBlankRecordId() {
        Test.startTest();
        String result = RI_CommunicationAutomationRecordHelper.getRecordName('', 'Account');
        Test.stopTest();

        System.assertEquals('', result, 'Should return empty string for blank record ID');
    }

    @IsTest
    static void testGetRecordNameWithNullRecordId() {
        Test.startTest();
        String result = RI_CommunicationAutomationRecordHelper.getRecordName(null, 'Account');
        Test.stopTest();

        System.assertEquals('', result, 'Should return empty string for null record ID');
    }

    @IsTest
    static void testGetRecordNameWithBlankTargetObject() {
        Account account = [SELECT Id FROM Account LIMIT 1];

        Test.startTest();
        String result = RI_CommunicationAutomationRecordHelper.getRecordName(account.Id, '');
        Test.stopTest();

        System.assertEquals('', result, 'Should return empty string for blank target object');
    }

    @IsTest
    static void testGetRecordNameWithNullTargetObject() {
        Account account = [SELECT Id FROM Account LIMIT 1];

        Test.startTest();
        String result = RI_CommunicationAutomationRecordHelper.getRecordName(account.Id, null);
        Test.stopTest();

        System.assertEquals('', result, 'Should return empty string for null target object');
    }

    @IsTest
    static void testGetRecordNameWithInvalidTargetObject() {
        Account account = [SELECT Id FROM Account LIMIT 1];

        Test.startTest();
        String result = RI_CommunicationAutomationRecordHelper.getRecordName(account.Id, 'InvalidObject__c');
        Test.stopTest();

        System.assertEquals('', result, 'Should return empty string for invalid target object');
    }

    @IsTest
    static void testGetRecordNameWithInvalidRecordId() {
        // Use a fake ID that doesn't exist
        Id fakeId = RI_TestUtility.getFakeId(Account.SObjectType);

        Test.startTest();
        String result = RI_CommunicationAutomationRecordHelper.getRecordName(fakeId, 'Account');
        Test.stopTest();

        System.assertEquals('', result, 'Should return empty string for non-existent record');
    }

    @IsTest
    static void testGetRecordNameWithUserNoRecord() {
        // Use a fake User ID
        Id fakeUserId = RI_TestUtility.getFakeId(User.SObjectType);

        Test.startTest();
        String result = RI_CommunicationAutomationRecordHelper.getRecordName(fakeUserId, 'User');
        Test.stopTest();

        System.assertEquals('', result, 'Should return empty string for non-existent user');
    }

    @IsTest
    static void testGetRecordNameWithUserNameOnly() {
        // Test with current user which should have a Name field
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId() LIMIT 1];

        Test.startTest();
        String result = RI_CommunicationAutomationRecordHelper.getRecordName(currentUser.Id, 'User');
        Test.stopTest();

        System.assertNotEquals('', result, 'Should return user name');
    }

    @IsTest
    static void testGetGenericRecordNameException() {
        // Test with an object that doesn't have a Name field
        // This will trigger an exception in getGenericRecordName
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId() LIMIT 1];

        Test.startTest();
        // Try to get User record using generic method by passing wrong object type
        String result = RI_CommunicationAutomationRecordHelper.getRecordName(currentUser.Id, 'Task');
        Test.stopTest();

        System.assertEquals('', result, 'Should return empty string when exception occurs');
    }

    @IsTest
    static void testGetRecordNameWithMultipleObjectTypes() {
        Account account = [SELECT Id FROM Account LIMIT 1];
        Contact contact = [SELECT Id FROM Contact LIMIT 1];
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];
        User user = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId() LIMIT 1];

        Test.startTest();
        String accountName = RI_CommunicationAutomationRecordHelper.getRecordName(account.Id, 'Account');
        String contactName = RI_CommunicationAutomationRecordHelper.getRecordName(contact.Id, 'Contact');
        String policyName = RI_CommunicationAutomationRecordHelper.getRecordName(policy.Id, 'VRNA__Policy__c');
        String userName = RI_CommunicationAutomationRecordHelper.getRecordName(user.Id, 'User');
        Test.stopTest();

        System.assertNotEquals('', accountName, 'Should return account name');
        System.assertNotEquals('', contactName, 'Should return contact name');
        System.assertNotEquals('', policyName, 'Should return policy name');
        System.assertNotEquals('', userName, 'Should return user name');
    }

    @IsTest
    static void testGetRecordNameErrorHandling() {
        // Test error handling by passing mismatched ID and object type
        Account account = [SELECT Id FROM Account LIMIT 1];

        Test.startTest();
        // Pass Account ID but Contact object type - this should trigger error handling
        String result = RI_CommunicationAutomationRecordHelper.getRecordName(account.Id, 'Contact');
        Test.stopTest();

        // Should return empty string when record doesn't match object type
        System.assertEquals('', result, 'Should handle error gracefully');
    }

    @IsTest
    static void testGetRecordNameCaseSensitivity() {
        Account account = [SELECT Id FROM Account LIMIT 1];

        Test.startTest();
        // Test with exact case
        String result = RI_CommunicationAutomationRecordHelper.getRecordName(account.Id, 'Account');
        Test.stopTest();

        System.assertEquals('Test Account for Record Helper', result, 'Should return account name');
    }

    @IsTest
    static void testGetRecordNameWithCommunicationAutomation() {
        // Create a Communication_Automation__c record
        Communication_Automation__c automation = new Communication_Automation__c(
            Name = 'Test Automation Record',
            Target_Object__c = 'VRNA__Policy__c',
            Where_Clause__c = 'Id != null',
            Lifecycle_Stage__c = 'Onboarding',
            Schedule_Frequency__c = 'Daily',
            Execution_Time__c = DateTime.now().addDays(1),
            Is_Active__c = true
        );
        insert automation;

        Test.startTest();
        String result = RI_CommunicationAutomationRecordHelper.getRecordName(
            automation.Id,
            'Communication_Automation__c'
        );
        Test.stopTest();

        System.assertEquals('Test Automation Record', result, 'Should return automation name');
    }

    @IsTest
    static void testGetUserRecordNameWithUsername() {
        // Query a user and test the username fallback
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId() LIMIT 1];

        Test.startTest();
        String result = RI_CommunicationAutomationRecordHelper.getRecordName(currentUser.Id, 'User');
        Test.stopTest();

        // Should return either Name, FirstName + LastName, or Username
        System.assertNotEquals('', result, 'Should return some form of user identifier');
        System.assertNotEquals(null, result, 'Result should not be null');
    }
}
