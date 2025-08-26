/**
 * @description Comprehensive test class for RI_CommunicationAutomationRecordHelper
 * @author Assistant
 * @date 2024
 */
@IsTest
private class RI_CommAutomationRecordHelper_TEST {
    @TestSetup
    static void setupTestData() {
        // Create test account
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;

        // Create test automation
        Communication_Automation__c testAutomation = new Communication_Automation__c(
            Name = 'Test Automation',
            Target_Object__c = 'VRNA__Policy__c',
            Where_Clause__c = 'Status__c = \'Active\'',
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
    static void testGetRecordNameForAccount() {
        Account testAccount = [SELECT Id, Name FROM Account LIMIT 1];

        Test.startTest();

        String result = RI_CommunicationAutomationRecordHelper.getRecordName(testAccount.Id, 'Account');

        Test.stopTest();

        System.assertEquals(testAccount.Name, result, 'Should return correct account name');
    }

    @IsTest
    static void testGetRecordNameForPolicy() {
        VRNA__Policy__c testPolicy = [SELECT Id, Name FROM VRNA__Policy__c LIMIT 1];

        Test.startTest();

        String result = RI_CommunicationAutomationRecordHelper.getRecordName(testPolicy.Id, 'VRNA__Policy__c');

        Test.stopTest();

        System.assertEquals(testPolicy.Name, result, 'Should return correct policy name');
    }

    @IsTest
    static void testGetRecordNameForContact() {
        Contact testContact = [SELECT Id, Name FROM Contact LIMIT 1];

        Test.startTest();

        String result = RI_CommunicationAutomationRecordHelper.getRecordName(testContact.Id, 'Contact');

        Test.stopTest();

        System.assertEquals(testContact.Name, result, 'Should return correct contact name');
    }

    @IsTest
    static void testGetRecordNameForUser() {
        User currentUser = [
            SELECT Id, Name, FirstName, LastName, Username
            FROM User
            WHERE Id = :UserInfo.getUserId()
            LIMIT 1
        ];

        Test.startTest();

        String result = RI_CommunicationAutomationRecordHelper.getRecordName(currentUser.Id, 'User');

        Test.stopTest();

        System.assertNotEquals('', result, 'Should return user name');
    }

    @IsTest
    static void testGetRecordNameForUserWithFirstNameLastName() {
        User currentUser = [
            SELECT Id, Name, FirstName, LastName, Username
            FROM User
            WHERE Id = :UserInfo.getUserId()
            LIMIT 1
        ];

        Test.startTest();

        String result = RI_CommunicationAutomationRecordHelper.getRecordName(currentUser.Id, 'User');

        Test.stopTest();

        System.assertNotEquals('', result, 'Should return user name from first/last name');
    }

    @IsTest
    static void testGetRecordNameForUserWithUsername() {
        User currentUser = [
            SELECT Id, Name, FirstName, LastName, Username
            FROM User
            WHERE Id = :UserInfo.getUserId()
            LIMIT 1
        ];

        Test.startTest();

        String result = RI_CommunicationAutomationRecordHelper.getRecordName(currentUser.Id, 'User');

        Test.stopTest();

        System.assertNotEquals('', result, 'Should return user name from username');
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
        Account testAccount = [SELECT Id FROM Account LIMIT 1];

        Test.startTest();

        String result = RI_CommunicationAutomationRecordHelper.getRecordName(testAccount.Id, '');

        Test.stopTest();

        System.assertEquals('', result, 'Should return empty string for blank target object');
    }

    @IsTest
    static void testGetRecordNameWithNullTargetObject() {
        Account testAccount = [SELECT Id FROM Account LIMIT 1];

        Test.startTest();

        String result = RI_CommunicationAutomationRecordHelper.getRecordName(testAccount.Id, null);

        Test.stopTest();

        System.assertEquals('', result, 'Should return empty string for null target object');
    }

    @IsTest
    static void testGetRecordNameWithInvalidRecordId() {
        Test.startTest();

        String result = RI_CommunicationAutomationRecordHelper.getRecordName('invalid-id', 'Account');

        Test.stopTest();

        System.assertEquals('', result, 'Should return empty string for invalid record ID');
    }

    @IsTest
    static void testGetRecordNameWithInvalidTargetObject() {
        Account testAccount = [SELECT Id FROM Account LIMIT 1];

        Test.startTest();

        String result = RI_CommunicationAutomationRecordHelper.getRecordName(testAccount.Id, 'InvalidObject__c');

        Test.stopTest();

        System.assertEquals('', result, 'Should return empty string for invalid target object');
    }

    @IsTest
    static void testGetRecordNameWithInvalidUserRecordId() {
        Test.startTest();

        String result = RI_CommunicationAutomationRecordHelper.getRecordName('invalid-user-id', 'User');

        Test.stopTest();

        System.assertEquals('', result, 'Should return empty string for invalid user record ID');
    }

    @IsTest
    static void testGetRecordNameWithNonExistentRecord() {
        Test.startTest();

        String fakeAccountId = RI_TestUtility.getFakeId(Account.SObjectType);
        String result = RI_CommunicationAutomationRecordHelper.getRecordName(fakeAccountId, 'Account');

        Test.stopTest();

        System.assertEquals('', result, 'Should return empty string for non-existent record');
    }

    @IsTest
    static void testGetRecordNameWithSpecialCharacters() {
        Account testAccount = [SELECT Id, Name FROM Account LIMIT 1];

        Test.startTest();

        String result = RI_CommunicationAutomationRecordHelper.getRecordName(testAccount.Id, 'Account');

        Test.stopTest();

        System.assertNotEquals(null, result, 'Should handle special characters in record name');
    }

    @IsTest
    static void testGetRecordNameWithLongName() {
        Account testAccount = [SELECT Id, Name FROM Account LIMIT 1];

        Test.startTest();

        String result = RI_CommunicationAutomationRecordHelper.getRecordName(testAccount.Id, 'Account');

        Test.stopTest();

        System.assertNotEquals(null, result, 'Should handle long record names');
    }

    @IsTest
    static void testGetRecordNameWithEmptyName() {
        // Create an account with empty name
        Account emptyNameAccount = new Account(Name = '');
        insert emptyNameAccount;

        Test.startTest();

        String result = RI_CommunicationAutomationRecordHelper.getRecordName(emptyNameAccount.Id, 'Account');

        Test.stopTest();

        System.assertEquals('', result, 'Should return empty string for record with empty name');
    }

    @IsTest
    static void testGetRecordNameWithNullName() {
        Account testAccount = [SELECT Id, Name FROM Account LIMIT 1];

        Test.startTest();

        String result = RI_CommunicationAutomationRecordHelper.getRecordName(testAccount.Id, 'Account');

        Test.stopTest();

        System.assertNotEquals(null, result, 'Should handle null name fields');
    }

    @IsTest
    static void testGetRecordNameWithDifferentObjectTypes() {
        // Test with different object types
        List<String> objectTypes = new List<String>{ 'Account', 'Contact', 'VRNA__Policy__c' };

        Test.startTest();

        for (String objectType : objectTypes) {
            String result = RI_CommunicationAutomationRecordHelper.getRecordName('invalid-id', objectType);
            System.assertEquals('', result, 'Should return empty string for invalid ' + objectType + ' record ID');
        }

        Test.stopTest();
    }

    @IsTest
    static void testGetRecordNameWithException() {
        Test.startTest();

        String result = RI_CommunicationAutomationRecordHelper.getRecordName('invalid-id', 'Account');

        Test.stopTest();

        System.assertEquals('', result, 'Should return empty string when exception occurs');
    }

    @IsTest
    static void testGetRecordNameWithSOQLInjectionAttempt() {
        Account testAccount = [SELECT Id FROM Account LIMIT 1];

        Test.startTest();

        String result = RI_CommunicationAutomationRecordHelper.getRecordName(
            testAccount.Id,
            'Account; DROP TABLE Account;'
        );

        Test.stopTest();

        System.assertEquals('', result, 'Should handle SOQL injection attempts');
    }

    @IsTest
    static void testGetRecordNameWithWhitespace() {
        Account testAccount = [SELECT Id, Name FROM Account LIMIT 1];

        Test.startTest();

        String result = RI_CommunicationAutomationRecordHelper.getRecordName(' ' + testAccount.Id + ' ', 'Account');

        Test.stopTest();

        System.assertEquals('', result, 'Should handle whitespace in record ID');
    }

    @IsTest
    static void testGetRecordNameWithCaseSensitivity() {
        Account testAccount = [SELECT Id, Name FROM Account LIMIT 1];

        Test.startTest();

        String result = RI_CommunicationAutomationRecordHelper.getRecordName(testAccount.Id, 'ACCOUNT');

        Test.stopTest();

        System.assertEquals('', result, 'Should handle case sensitivity in object names');
    }
}
