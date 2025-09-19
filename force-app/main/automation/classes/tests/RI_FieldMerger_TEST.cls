/**
 * @description Test class for RI_FieldMerger
 * @author Renegade
 */
@isTest
public class RI_FieldMerger_TEST {
    @isTest
    static void testMergeTemplateWithSObject() {
        // Create test data
        Contact testContact = new Contact(
            FirstName = 'John',
            LastName = 'Doe',
            Email = 'john.doe@test.com',
            Phone = '(555) 123-4567'
        );
        insert testContact;

        // Create HTML template with merge fields
        String htmlTemplate =
            '<p>Hello {!Contact.FirstName} {!Contact.LastName}!</p>' +
            '<p>Your email is {!Contact.Email} and phone is {!Contact.Phone}.</p>';

        // Create data map
        Map<String, Object> dataMap = new Map<String, Object>();
        dataMap.put('Contact', testContact);

        // Test merge
        Test.startTest();
        String result = RI_FieldMerger.mergeTemplateWithMap(htmlTemplate, dataMap);
        Test.stopTest();

        // Assertions
        System.assert(result.contains('John'), 'Should contain first name');
        System.assert(result.contains('Doe'), 'Should contain last name');
        System.assert(result.contains('john.doe@test.com'), 'Should contain email');
        System.assert(result.contains('(555) 123-4567'), 'Should contain phone');
    }

    @isTest
    static void testMergeTemplateWithMap() {
        // Create HTML template
        String htmlTemplate =
            '<p>Policy: {!VRNA__Policy__c.Name}</p>' + '<p>Premium: {!VRNA__Policy__c.VRNA__Premium__c}</p>';

        // Create data map
        Map<String, Object> dataMap = new Map<String, Object>();
        Map<String, Object> policyData = new Map<String, Object>();
        policyData.put('Name', 'POL-2024-001');
        policyData.put('VRNA__Premium__c', 2500.00);
        dataMap.put('VRNA__Policy__c', policyData);

        // Test merge
        Test.startTest();
        String result = RI_FieldMerger.mergeTemplateWithMap(htmlTemplate, dataMap);
        Test.stopTest();

        // Assertions
        System.assert(result.contains('POL-2024-001'), 'Should contain policy name');
        System.assert(result.contains('2500.00'), 'Should contain premium amount');
    }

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
    static void testEmptyTemplate() {
        Test.startTest();
        String result = RI_FieldMerger.mergeTemplateWithMap('', new Map<String, Object>());
        Test.stopTest();

        System.assertEquals('', result, 'Empty template should return empty string');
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

        User testUser = new User(
            FirstName = 'Test',
            LastName = 'User',
            Email = 'test.user@test.com',
            Username = 'testuser@test.com.test',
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
            '<p>Hello {!Contact.FirstName} {!Contact.LastName}!</p>' +
            '<p>Your email is {!Contact.Email}.</p>' +
            '<p>User: {!User.FirstName} {!User.LastName}</p>';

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

    @isTest
    static void testMergeTemplateWithMapRecords() {
        // Create test data
        Contact testContact = new Contact(FirstName = 'Bob', LastName = 'Johnson', Email = 'bob.johnson@test.com');
        insert testContact;

        // Create HTML template
        String htmlTemplate = '<p>Contact: {!Contact.FirstName} {!Contact.LastName}</p>';

        // Create data map with SObject
        Map<String, Object> dataMap = new Map<String, Object>();
        dataMap.put('Contact', testContact);

        // Test merge with map method
        Test.startTest();
        String result = RI_FieldMerger.mergeTemplateWithMap(htmlTemplate, dataMap);
        Test.stopTest();

        // Assertions
        System.assert(result.contains('Bob'), 'Should contain first name');
        System.assert(result.contains('Johnson'), 'Should contain last name');
    }
}
