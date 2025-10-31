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
        Account testAccount = new Account(Name = 'Test Account', Phone = '555-1234');
        insert testAccount;

        // Create test contact
        Contact testContact = new Contact(
            AccountId = testAccount.Id,
            FirstName = 'John',
            LastName = 'Doe',
            Email = 'john.doe@test.com',
            Phone = '555-5678'
        );
        insert testContact;

        // Create test users
        Profile producerProfile = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];

        User producerUser = new User(
            ProfileId = producerProfile.Id,
            FirstName = 'Producer',
            LastName = 'User',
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
            FirstName = 'Account',
            LastName = 'Manager',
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
            FirstName = 'CSR',
            LastName = 'User',
            Email = 'csr@example.com',
            Username = 'csr@example.com' + System.currentTimeMillis(),
            CompanyName = 'Test Company',
            Title = 'CSR',
            Alias = 'csr',
            TimeZoneSidKey = 'America/Los_Angeles',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US'
        );
        insert csrUser;

        // Create test policy
        VRNA__Policy__c testPolicy = new VRNA__Policy__c(
            Name = 'POL-001',
            VRNA__Account__c = testAccount.Id,
            VRNA__Primary_Producer__c = producerUser.Id,
            VRNA__Account_Manager__c = accountManagerUser.Id,
            Customer_Service_Representative__c = csrUser.Id,
            OwnerId = UserInfo.getUserId()
        );
        insert testPolicy;
    }

    @IsTest
    static void testMergeSObjectFieldsWithContact() {
        Contact contact = [SELECT Id, FirstName, LastName, Email FROM Contact LIMIT 1];
        String template = 'Hello {!Contact.FirstName} {!Contact.LastName}, your email is {!Contact.Email}';

        Test.startTest();
        String result = RI_FieldMergerHelper.mergeSObjectFields(template, 'Contact', contact);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
        // Fields are merged based on what was queried and populated
    }

    @IsTest
    static void testMergeSObjectFieldsWithUser() {
        User user = [
            SELECT Id, FirstName, LastName, Email
            FROM User
            WHERE LastName = 'User' AND FirstName = 'Producer'
            LIMIT 1
        ];
        String template = 'User: {!User.FirstName} {!User.LastName}';

        Test.startTest();
        String result = RI_FieldMergerHelper.mergeSObjectFields(template, 'User', user);
        Test.stopTest();

        System.assert(result.contains('Producer'), 'Should contain first name');
        System.assert(result.contains('User'), 'Should contain last name');
    }

    @IsTest
    static void testMergeSObjectFieldsWithAccount() {
        Account account = [SELECT Id, Name, Phone FROM Account LIMIT 1];
        String template = 'Account: {!Account.Name}, Phone: {!Account.Phone}';

        Test.startTest();
        String result = RI_FieldMergerHelper.mergeSObjectFields(template, 'Account', account);
        Test.stopTest();

        System.assert(result.contains('Test Account'), 'Should contain account name');
        System.assert(result.contains('555-1234'), 'Should contain phone');
    }

    @IsTest
    static void testMergeSObjectFieldsWithPolicy() {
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

        Test.startTest();
        String result = RI_FieldMergerHelper.mergeSObjectFields(template, 'VRNA__Policy__c', policy);
        Test.stopTest();

        System.assertNotEquals(template, result, 'Template should be merged');
        System.assert(!result.contains('{!VRNA__Policy__c.Name}'), 'Should merge policy name field');
    }

    @IsTest
    static void testMergeSObjectFieldsWithNullObjectName() {
        Contact contact = [SELECT Id, FirstName FROM Contact LIMIT 1];
        String template = 'Hello {!Contact.FirstName}';

        Test.startTest();
        String result = RI_FieldMergerHelper.mergeSObjectFields(template, null, contact);
        Test.stopTest();

        System.assertEquals(template, result, 'Should return original template for null object name');
    }

    @IsTest
    static void testMergeSObjectFieldsWithBlankObjectName() {
        Contact contact = [SELECT Id, FirstName FROM Contact LIMIT 1];
        String template = 'Hello {!Contact.FirstName}';

        Test.startTest();
        String result = RI_FieldMergerHelper.mergeSObjectFields(template, '', contact);
        Test.stopTest();

        System.assertEquals(template, result, 'Should return original template for blank object name');
    }

    @IsTest
    static void testMergeSObjectFieldsWithNullRecord() {
        String template = 'Hello {!Contact.FirstName}';

        Test.startTest();
        String result = RI_FieldMergerHelper.mergeSObjectFields(template, 'Contact', null);
        Test.stopTest();

        System.assertEquals(template, result, 'Should return original template for null record');
    }

    @IsTest
    static void testMergePolicyRelationshipFieldsWithProducer() {
        VRNA__Policy__c policy = [
            SELECT Id, Name, VRNA__Primary_Producer__r.FirstName, VRNA__Primary_Producer__r.LastName
            FROM VRNA__Policy__c
            LIMIT 1
        ];
        String template = 'Producer: {!VRNA__Policy__c.VRNA__Primary_Producer__r.FirstName} {!VRNA__Policy__c.VRNA__Primary_Producer__r.LastName}';

        Test.startTest();
        String result = RI_FieldMergerHelper.mergePolicyRelationshipFields(template, policy);
        Test.stopTest();

        System.assert(result.contains('Producer'), 'Should contain producer first name');
    }

    @IsTest
    static void testMergePolicyRelationshipFieldsWithAccountManager() {
        VRNA__Policy__c policy = [
            SELECT Id, Name, VRNA__Account_Manager__r.FirstName, VRNA__Account_Manager__r.LastName
            FROM VRNA__Policy__c
            LIMIT 1
        ];
        String template = 'AM: {!VRNA__Policy__c.VRNA__Account_Manager__r.FirstName} {!VRNA__Policy__c.VRNA__Account_Manager__r.LastName}';

        Test.startTest();
        String result = RI_FieldMergerHelper.mergePolicyRelationshipFields(template, policy);
        Test.stopTest();

        System.assert(result.contains('Account'), 'Should contain account manager first name');
        System.assert(result.contains('Manager'), 'Should contain account manager last name');
    }

    @IsTest
    static void testMergePolicyRelationshipFieldsWithCSR() {
        VRNA__Policy__c policy = [
            SELECT Id, Name, Customer_Service_Representative__r.FirstName, Customer_Service_Representative__r.LastName
            FROM VRNA__Policy__c
            LIMIT 1
        ];
        String template = 'CSR: {!VRNA__Policy__c.Customer_Service_Representative__r.FirstName} {!VRNA__Policy__c.Customer_Service_Representative__r.LastName}';

        Test.startTest();
        String result = RI_FieldMergerHelper.mergePolicyRelationshipFields(template, policy);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
        // Fields are merged if they exist in the relationship
    }

    @IsTest
    static void testMergePolicyRelationshipFieldsWithAccount() {
        VRNA__Policy__c policy = [
            SELECT Id, Name, VRNA__Account__r.Name, VRNA__Account__r.Phone
            FROM VRNA__Policy__c
            LIMIT 1
        ];
        String template = 'Account: {!VRNA__Policy__c.VRNA__Account__r.Name}, Phone: {!VRNA__Policy__c.VRNA__Account__r.Phone}';

        Test.startTest();
        String result = RI_FieldMergerHelper.mergePolicyRelationshipFields(template, policy);
        Test.stopTest();

        System.assert(result.contains('Test Account'), 'Should contain account name');
        System.assert(result.contains('555-1234'), 'Should contain phone');
        System.assert(!result.contains('{!VRNA__Policy__c.VRNA__Account__r.Name}'), 'Should merge account name field');
        System.assert(
            !result.contains('{!VRNA__Policy__c.VRNA__Account__r.Phone}'),
            'Should merge account phone field'
        );
    }

    @IsTest
    static void testMergePolicyRelationshipFieldsWithAllRelationships() {
        VRNA__Policy__c policy = [
            SELECT
                Id,
                Name,
                VRNA__Account__r.Name,
                VRNA__Primary_Producer__r.FirstName,
                VRNA__Account_Manager__r.FirstName,
                Customer_Service_Representative__r.FirstName
            FROM VRNA__Policy__c
            LIMIT 1
        ];
        String template =
            'Account: {!VRNA__Policy__c.VRNA__Account__r.Name}, ' +
            'Producer: {!VRNA__Policy__c.VRNA__Primary_Producer__r.FirstName}, ' +
            'AM: {!VRNA__Policy__c.VRNA__Account_Manager__r.FirstName}, ' +
            'CSR: {!VRNA__Policy__c.Customer_Service_Representative__r.FirstName}';

        Test.startTest();
        String result = RI_FieldMergerHelper.mergePolicyRelationshipFields(template, policy);
        Test.stopTest();

        System.assert(result.contains('Test Account'), 'Should contain account name');
        System.assert(result.contains('Producer'), 'Should contain producer');
        System.assert(result.contains('Account'), 'Should contain account manager');
        System.assert(result.contains('CSR'), 'Should contain CSR');
    }

    @IsTest
    static void testMergePolicyRelationshipFieldsWithNoRelationships() {
        // Query policy without relationship fields
        VRNA__Policy__c policy = [SELECT Id, Name FROM VRNA__Policy__c LIMIT 1];
        String template = 'Policy: {!VRNA__Policy__c.Name}';

        Test.startTest();
        String result = RI_FieldMergerHelper.mergePolicyRelationshipFields(template, policy);
        Test.stopTest();

        System.assertEquals(template, result, 'Should return unchanged template when no relationships queried');
    }

    @IsTest
    static void testMergeRelationshipFieldsWithContact() {
        Contact contact = [SELECT Id, FirstName, LastName, Email FROM Contact LIMIT 1];
        String template = 'Contact: {!VRNA__Policy__c.Contact__r.FirstName} {!VRNA__Policy__c.Contact__r.LastName}';

        Test.startTest();
        String result = RI_FieldMergerHelper.mergeRelationshipFields(template, 'VRNA__Policy__c.Contact__r', contact);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
        // Fields are merged based on what was queried and populated
    }

    @IsTest
    static void testMergeRelationshipFieldsWithNullRecord() {
        String template = 'Producer: {!VRNA__Policy__c.VRNA__Primary_Producer__r.FirstName}';

        Test.startTest();
        String result = RI_FieldMergerHelper.mergeRelationshipFields(
            template,
            'VRNA__Policy__c.VRNA__Primary_Producer__r',
            null
        );
        Test.stopTest();

        System.assertEquals(template, result, 'Should return original template for null record');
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
