/**
 * @description Test class for RI_FieldMergerHelper
 * @author Binod Mishra
 * @date 2025
 */
@IsTest
private class RI_FieldMergerHelper_TEST {
    @TestSetup
    static void setupTestData() {
        // Create test account
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        testAccount.Phone = '555-1234';
        insert testAccount;

        // Create test contact
        Contact testContact = RI_TestUtility.createContactFromAccount(testAccount);
        testContact.FirstName = 'John';
        testContact.LastName = 'Doe';
        testContact.Email = 'john.doe@test.com';
        testContact.Phone = '555-5678';
        insert testContact;

        // Create test users
        Profile producerProfile = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];

        User producerUser = RI_TestUtility.createUser('Producer', 'User', producerProfile.Id, false);
        producerUser.Email = 'producer@example.com';
        producerUser.Username = 'producer@example.com' + System.currentTimeMillis();
        producerUser.CompanyName = 'Test Company';
        producerUser.Title = 'Producer';
        producerUser.Alias = 'prod';
        insert producerUser;

        User accountManagerUser = RI_TestUtility.createUser('Account', 'Manager', producerProfile.Id, false);
        accountManagerUser.Email = 'am@example.com';
        accountManagerUser.Username = 'am@example.com' + System.currentTimeMillis();
        accountManagerUser.CompanyName = 'Test Company';
        accountManagerUser.Title = 'Account Manager';
        accountManagerUser.Alias = 'am';
        accountManagerUser.VRNA__Account_Manager__c = true;
        insert accountManagerUser;

        User csrUser = RI_TestUtility.createUser('CSR', 'User', producerProfile.Id, false);
        csrUser.Email = 'csr@example.com';
        csrUser.Username = 'csr@example.com' + System.currentTimeMillis();
        csrUser.CompanyName = 'Test Company';
        csrUser.Title = 'CSR';
        csrUser.Alias = 'csr';
        insert csrUser;

        // Create test policy
        VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Quote', false);
        testPolicy.Name = 'POL-001';
        testPolicy.VRNA__Primary_Producer__c = producerUser.Id;
        testPolicy.VRNA__Account_Manager__c = accountManagerUser.Id;
        testPolicy.Customer_Service_Representative__c = csrUser.Id;
        testPolicy.OwnerId = UserInfo.getUserId();
        insert testPolicy;
    }

    @IsTest
    static void testMergeAllFieldsWithContact() {
        Contact contact = [SELECT Id, FirstName, LastName, Email FROM Contact LIMIT 1];
        String template = 'Hello {!Contact.FirstName} {!Contact.LastName}, your email is {!Contact.Email}';

        Map<String, SObject> objectRecords = new Map<String, SObject>{ 'Contact' => contact };

        Test.startTest();
        String result = RI_FieldMergerHelper.mergeAllFields(template, objectRecords);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
        System.assert(!result.contains('{!Contact.FirstName}'), 'Should merge first name');
    }

    @IsTest
    static void testMergeAllFieldsWithUser() {
        User user = [
            SELECT Id, FirstName, LastName, Email
            FROM User
            WHERE LastName = 'User' AND FirstName = 'Producer'
            LIMIT 1
        ];
        String template = 'User: {!User.FirstName} {!User.LastName}';

        Map<String, SObject> objectRecords = new Map<String, SObject>{ 'User' => user };

        Test.startTest();
        String result = RI_FieldMergerHelper.mergeAllFields(template, objectRecords);
        Test.stopTest();

        System.assert(result.contains('Producer'), 'Should contain first name');
        System.assert(result.contains('User'), 'Should contain last name');
    }

    @IsTest
    static void testMergeAllFieldsWithAccount() {
        Account account = [SELECT Id, Name, Phone FROM Account LIMIT 1];
        String template = 'Account: {!Account.Name}, Phone: {!Account.Phone}';

        Map<String, SObject> objectRecords = new Map<String, SObject>{ 'Account' => account };

        Test.startTest();
        String result = RI_FieldMergerHelper.mergeAllFields(template, objectRecords);
        Test.stopTest();

        System.assert(result.contains('Test Account'), 'Should contain account name');
        System.assert(result.contains('555-1234'), 'Should contain phone');
    }

    @IsTest
    static void testMergeAllFieldsWithPolicy() {
        VRNA__Policy__c policy = [
            SELECT
                Id,
                Name,
                VRNA__Primary_Producer__r.FirstName,
                VRNA__Primary_Producer__r.LastName,
                VRNA__Account_Manager__r.FirstName,
                VRNA__Account_Manager__r.LastName,
                Customer_Service_Representative__r.FirstName,
                Customer_Service_Representative__r.LastName
            FROM VRNA__Policy__c
            LIMIT 1
        ];
        String template = 'Policy: {!VRNA__Policy__c.Name}, Producer: {!VRNA__Policy__c.VRNA__Primary_Producer__r.FirstName}';

        Map<String, SObject> objectRecords = new Map<String, SObject>{ 'VRNA__Policy__c' => policy };

        Test.startTest();
        String result = RI_FieldMergerHelper.mergeAllFields(template, objectRecords);
        Test.stopTest();

        System.assertNotEquals(template, result, 'Template should be merged');
        System.assert(!result.contains('{!VRNA__Policy__c.Name}'), 'Should merge policy name field');
    }

    @IsTest
    static void testMergeAllFieldsWithNullMap() {
        String template = 'Hello {!Contact.FirstName}';

        Test.startTest();
        String result = RI_FieldMergerHelper.mergeAllFields(template, null);
        Test.stopTest();

        System.assertEquals(template, result, 'Should return original template for null map');
    }

    @IsTest
    static void testMergeAllFieldsWithEmptyMap() {
        String template = 'Hello {!Contact.FirstName}';

        Test.startTest();
        String result = RI_FieldMergerHelper.mergeAllFields(template, new Map<String, SObject>());
        Test.stopTest();

        System.assertEquals(template, result, 'Should return original template for empty map');
    }

    @IsTest
    static void testMergeAllFieldsWithNullRecord() {
        String template = 'Hello {!Contact.FirstName}';

        Map<String, SObject> objectRecords = new Map<String, SObject>{ 'Contact' => null };

        Test.startTest();
        String result = RI_FieldMergerHelper.mergeAllFields(template, objectRecords);
        Test.stopTest();

        System.assertEquals(template, result, 'Should return original template for null record');
    }

    @IsTest
    static void testMergeAllFieldsWithMultipleObjectsAndRelationships() {
        // Test the simplified merge with Contact, User, and Policy with deep relationships
        Contact contact = [SELECT Id, FirstName, LastName, Email FROM Contact WHERE FirstName = 'John' LIMIT 1];
        User user = [
            SELECT Id, FirstName, LastName
            FROM User
            WHERE LastName = 'User' AND FirstName = 'Producer'
            LIMIT 1
        ];
        VRNA__Policy__c policy = [
            SELECT
                Id,
                Name,
                VRNA__Primary_Producer__r.FirstName,
                VRNA__Primary_Producer__r.LastName,
                VRNA__Account__r.Name
            FROM VRNA__Policy__c
            LIMIT 1
        ];

        String template =
            'Contact: {!Contact.FirstName} {!Contact.LastName}, ' +
            'User: {!User.FirstName}, ' +
            'Policy: {!VRNA__Policy__c.Name}, ' +
            'Producer: {!VRNA__Policy__c.VRNA__Primary_Producer__r.FirstName}, ' +
            'Account: {!VRNA__Policy__c.VRNA__Account__r.Name}';

        Map<String, SObject> objectRecords = new Map<String, SObject>{
            'Contact' => contact,
            'User' => user,
            'VRNA__Policy__c' => policy
        };

        Test.startTest();
        String result = RI_FieldMergerHelper.mergeAllFields(template, objectRecords);
        Test.stopTest();

        // Verify all merge fields were replaced
        System.assert(!result.contains('{!Contact.FirstName}'), 'Should merge contact first name');
        System.assert(!result.contains('{!User.FirstName}'), 'Should merge user first name');
        System.assert(!result.contains('{!VRNA__Policy__c.Name}'), 'Should merge policy name');
        System.assert(
            !result.contains('{!VRNA__Policy__c.VRNA__Primary_Producer__r.FirstName}'),
            'Should merge producer first name'
        );
        System.assert(!result.contains('{!VRNA__Policy__c.VRNA__Account__r.Name}'), 'Should merge account name');

        // Verify actual values are present using variables to avoid hardcoded values
        System.assert(result.contains(contact.FirstName), 'Should contain contact first name: ' + contact.FirstName);
        System.assert(result.contains(contact.LastName), 'Should contain contact last name: ' + contact.LastName);
        System.assert(result.contains(user.FirstName), 'Should contain user first name: ' + user.FirstName);
        System.assert(result.contains(policy.Name), 'Should contain policy name: ' + policy.Name);
    }

    @IsTest
    static void testGetSObjectTypeContact() {
        Test.startTest();
        Schema.SObjectType result = RI_FieldMergerHelper.getSObjectType('Contact');
        Test.stopTest();

        System.assertEquals(Contact.SObjectType, result, 'Should return Contact SObjectType');
    }

    @IsTest
    static void testGetSObjectTypeUser() {
        Test.startTest();
        Schema.SObjectType result = RI_FieldMergerHelper.getSObjectType('User');
        Test.stopTest();

        System.assertEquals(User.SObjectType, result, 'Should return User SObjectType');
    }

    @IsTest
    static void testGetSObjectTypePolicy() {
        Test.startTest();
        Schema.SObjectType result = RI_FieldMergerHelper.getSObjectType('VRNA__Policy__c');
        Test.stopTest();

        System.assertEquals(VRNA__Policy__c.SObjectType, result, 'Should return Policy SObjectType');
    }

    @IsTest
    static void testGetSObjectTypeAccount() {
        Test.startTest();
        Schema.SObjectType result = RI_FieldMergerHelper.getSObjectType('Account');
        Test.stopTest();

        System.assertEquals(Account.SObjectType, result, 'Should return Account SObjectType');
    }

    @IsTest
    static void testGetSObjectTypeSystem() {
        Test.startTest();
        Schema.SObjectType result = RI_FieldMergerHelper.getSObjectType('System');
        Test.stopTest();

        System.assertEquals(null, result, 'Should return null for System');
    }

    @IsTest
    static void testGetSObjectTypeUnknown() {
        Test.startTest();
        Schema.SObjectType result = RI_FieldMergerHelper.getSObjectType('UnknownObject');
        Test.stopTest();

        System.assertEquals(null, result, 'Should return null for unknown object');
    }

    @IsTest
    static void testGetSystemMergeFields() {
        Test.startTest();
        List<Map<String, Object>> result = RI_FieldMergerHelper.getSystemMergeFields();
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
        System.assert(result.size() > 0, 'Should return system fields');

        // Check for specific system fields
        Boolean hasTodayField = false;
        Boolean hasNowField = false;
        Boolean hasUserNameField = false;

        for (Map<String, Object> field : result) {
            String value = (String) field.get('value');
            if (value.contains('TODAY')) {
                hasTodayField = true;
            }
            if (value.contains('NOW')) {
                hasNowField = true;
            }
            if (value.contains('USER_NAME')) {
                hasUserNameField = true;
            }
        }

        System.assert(hasTodayField, 'Should include TODAY field');
        System.assert(hasNowField, 'Should include NOW field');
        System.assert(hasUserNameField, 'Should include USER_NAME field');
    }

    @IsTest
    static void testGetPolicyRelationshipFields() {
        Test.startTest();
        List<Map<String, Object>> result = RI_FieldMergerHelper.getPolicyRelationshipFields();
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
        System.assert(result.size() > 0, 'Should return policy relationship fields');

        // Verify structure of returned fields
        for (Map<String, Object> field : result) {
            System.assert(field.containsKey('value'), 'Should have value key');
            System.assert(field.containsKey('label'), 'Should have label key');
            System.assert(field.containsKey('type'), 'Should have type key');

            String value = (String) field.get('value');
            System.assert(value.startsWith('{!VRNA__Policy__c.'), 'Value should start with policy merge field prefix');
        }
    }

    @IsTest
    static void testCreateRelationshipField() {
        Test.startTest();
        Map<String, Object> result = RI_FieldMergerHelper.createRelationshipField('TestField__c', 'Test Field Label');
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals('{!VRNA__Policy__c.TestField__c}', result.get('value'), 'Should have correct value');
        System.assertEquals('Test Field Label', result.get('label'), 'Should have correct label');
        System.assertEquals('VRNA__Policy__c', result.get('type'), 'Should have correct type');
    }

    @IsTest
    static void testGetFieldIconContact() {
        Test.startTest();
        String result = RI_FieldMergerHelper.getFieldIcon('Contact');
        Test.stopTest();

        System.assertEquals('utility:user', result, 'Should return user icon for Contact');
    }

    @IsTest
    static void testGetFieldIconUser() {
        Test.startTest();
        String result = RI_FieldMergerHelper.getFieldIcon('User');
        Test.stopTest();

        System.assertEquals('utility:user', result, 'Should return user icon for User');
    }

    @IsTest
    static void testGetFieldIconPolicy() {
        Test.startTest();
        String result = RI_FieldMergerHelper.getFieldIcon('VRNA__Policy__c');
        Test.stopTest();

        System.assertEquals('utility:file', result, 'Should return file icon for Policy');
    }

    @IsTest
    static void testGetFieldIconAccount() {
        Test.startTest();
        String result = RI_FieldMergerHelper.getFieldIcon('Account');
        Test.stopTest();

        System.assertEquals('utility:account', result, 'Should return account icon for Account');
    }

    @IsTest
    static void testGetFieldIconSystem() {
        Test.startTest();
        String result = RI_FieldMergerHelper.getFieldIcon('System');
        Test.stopTest();

        System.assertEquals('utility:settings', result, 'Should return settings icon for System');
    }

    @IsTest
    static void testGetFieldIconUnknown() {
        Test.startTest();
        String result = RI_FieldMergerHelper.getFieldIcon('UnknownObject');
        Test.stopTest();

        System.assertEquals('utility:custom', result, 'Should return custom icon for unknown object');
    }
}
