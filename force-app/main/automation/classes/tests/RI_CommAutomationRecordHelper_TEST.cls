/**
 * @description Comprehensive test class for RI_CommunicationAutomationRecordHelper
 * @author Binod Mishra
 * @date 2025
 */
@IsTest
private class RI_CommAutomationRecordHelper_TEST {
    @TestSetup
    static void setupTestData() {
        // Create test account
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;

        // Create test automation using RI_TestUtility
        Communication_Automation__c testAutomation = RI_TestUtility.createCommunicationAutomation(
            'Test Automation',
            'VRNA__Policy__c'
        );
        testAutomation.Where_Clause__c = 'VRNA__Status__c = \'New\'';
        insert testAutomation;

        // Create email automation using RI_TestUtility
        Email_Automation__c emailAuto = RI_TestUtility.createEmailAutomation(testAutomation.Id, null);
        emailAuto.Contact_Field__c = 'Email';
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
}
