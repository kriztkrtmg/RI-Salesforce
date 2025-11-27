/**
 * @description Test class for RI_FieldMerger
 * @author Binod Mishra
 * @date 2025
 */
@isTest
public class RI_FieldMerger_TEST {
    @isTest
    static void testGetAvailableMergeFields() {
        Test.startTest();
        List<Map<String, Object>> contactFields = RI_FieldMerger.getAvailableMergeFields('Contact');
        List<Map<String, Object>> userFields = RI_FieldMerger.getAvailableMergeFields('User');
        List<Map<String, Object>> systemFields = RI_FieldMerger.getAvailableMergeFields('System');
        Test.stopTest();

        // Assertions
        System.assert(!contactFields.isEmpty(), 'Contact fields should not be empty');
        System.assert(!userFields.isEmpty(), 'User fields should not be empty');
        System.assert(!systemFields.isEmpty(), 'System fields should not be empty');

        // Check that fields have correct structure
        Map<String, Object> firstContactField = contactFields[0];
        System.assert(firstContactField.containsKey('value'), 'Field should have value');
        System.assert(firstContactField.containsKey('label'), 'Field should have label');
        System.assert(firstContactField.containsKey('type'), 'Field should have type');
        System.assert(firstContactField.containsKey('icon'), 'Field should have icon');
    }

    @isTest
    static void testFormatFieldValue() {
        // Test different field value types
        Test.startTest();
        String dateResult = RI_FieldMerger.formatFieldValue(Date.today());
        String decimalResult = RI_FieldMerger.formatFieldValue(1234.567);
        String stringResult = RI_FieldMerger.formatFieldValue('Test String');
        String nullResult = RI_FieldMerger.formatFieldValue(null);
        Test.stopTest();

        // Assertions
        System.assert(String.isNotBlank(dateResult), 'Date should be formatted');
        System.assertEquals('1234.57', decimalResult, 'Decimal should be formatted with 2 decimal places');
        System.assertEquals('Test String', stringResult, 'String should remain unchanged');
        System.assertEquals('', nullResult, 'Null should return empty string');
    }

    @isTest
    static void testNullDataMap() {
        String htmlTemplate = '<p>Test content</p>';

        Test.startTest();
        String result = RI_FieldMerger.mergeTemplate(htmlTemplate, null);
        Test.stopTest();

        System.assertEquals(htmlTemplate, result, 'Null data map should return original template');
    }

    @isTest
    static void testMergeTemplateWithSObjectRecords() {
        // Create test data
        Contact testContact = new Contact(
            FirstName = 'Jane',
            LastName = 'Smith',
            Email = 'jane.smith@test.com',
            Phone = '(555) 987-6543'
        );
        insert testContact;

        String uniqueUsername = 'testuser' + System.now().getTime() + '@test.com.test';
        User testUser = new User(
            FirstName = 'Test',
            LastName = 'User',
            Email = 'test.user@test.com',
            Username = uniqueUsername,
            Alias = 'tuser',
            TimeZoneSidKey = 'America/New_York',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ProfileId = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1]
            .Id
        );
        insert testUser;

        // Create HTML template with merge fields
        String htmlTemplate =
            '<p>Hello [!Contact.FirstName] [!Contact.LastName]!</p>' +
            '<p>Your email is [!Contact.Email].</p>' +
            '<p>User: [!User.FirstName] [!User.LastName]</p>';

        // Test merge with individual SObject parameters
        Test.startTest();
        String result = RI_FieldMerger.mergeTemplate(htmlTemplate, testContact, testUser, null, null);
        Test.stopTest();

        // Assertions
        System.assert(result.contains('Jane'), 'Should contain contact first name');
        System.assert(result.contains('Smith'), 'Should contain contact last name');
        System.assert(result.contains('jane.smith@test.com'), 'Should contain contact email');
        System.assert(result.contains('Test'), 'Should contain user first name');
        System.assert(result.contains('User'), 'Should contain user last name');
    }
}
