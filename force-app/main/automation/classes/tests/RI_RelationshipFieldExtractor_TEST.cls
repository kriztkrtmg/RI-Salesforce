/**
 * @description Test class for RI_RelationshipFieldExtractor
 * @author Binod Mishra
 * @date 2025
 */
@IsTest
private class RI_RelationshipFieldExtractor_TEST {
    @TestSetup
    static void setupTestData() {
        // Create test users using standard User creation
        Profile producerProfile = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];

        User producerUser = new User(
            ProfileId = producerProfile.Id,
            FirstName = 'Test',
            LastName = 'Producer',
            Email = 'testproducer@test.com',
            Username = 'testproducer@test.com' + System.currentTimeMillis(),
            CompanyName = 'Test Company',
            Title = 'Producer',
            Alias = 'tprod',
            TimeZoneSidKey = 'America/Los_Angeles',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US'
        );
        insert producerUser;

        User accountManagerUser = new User(
            ProfileId = producerProfile.Id,
            FirstName = 'Test',
            LastName = 'AccountManager',
            Email = 'testam@test.com',
            Username = 'testam@test.com' + System.currentTimeMillis(),
            CompanyName = 'Test Company',
            Title = 'Account Manager',
            Alias = 'tam',
            TimeZoneSidKey = 'America/Los_Angeles',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US'
        );
        insert accountManagerUser;

        // Create test account using RI_TestUtility
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        testAccount.VRNA__Primary_Producer__c = producerUser.Id;
        testAccount.VRNA__Account_Manager__c = accountManagerUser.Id;
        insert testAccount;
    }

    @IsTest
    static void testExtractProducerFields() {
        Account testAccount = [
            SELECT Id, VRNA__Primary_Producer__c, VRNA__Primary_Producer__r.Name
            FROM Account
            LIMIT 1
        ];

        Map<String, Object> fields = new Map<String, Object>();

        Test.startTest();
        RI_RelationshipFieldExtractor.extractProducerFields(testAccount, fields);
        Test.stopTest();

        System.assert(fields.containsKey('Producer'), 'Producer field should be populated');
        System.assert(fields.containsKey('ProducerId'), 'ProducerId field should be populated');
        System.assert(fields.containsKey('ProducerUrl'), 'ProducerUrl field should be populated');
        System.assertEquals(testAccount.VRNA__Primary_Producer__c, fields.get('ProducerId'), 'ProducerId should match');
    }

    @IsTest
    static void testExtractAccountManagerFields() {
        Account testAccount = [
            SELECT Id, VRNA__Account_Manager__c, VRNA__Account_Manager__r.Name
            FROM Account
            LIMIT 1
        ];

        Map<String, Object> fields = new Map<String, Object>();

        Test.startTest();
        RI_RelationshipFieldExtractor.extractAccountManagerFields(testAccount, fields);
        Test.stopTest();

        System.assert(fields.containsKey('AccountManager'), 'AccountManager field should be populated');
        System.assert(fields.containsKey('AccountManagerId'), 'AccountManagerId field should be populated');
        System.assert(fields.containsKey('AccountManagerUrl'), 'AccountManagerUrl field should be populated');
        System.assertEquals(
            testAccount.VRNA__Account_Manager__c,
            fields.get('AccountManagerId'),
            'AccountManagerId should match'
        );
    }

    @IsTest
    static void testExtractOwnerFields() {
        Account testAccount = [SELECT Id, OwnerId, Owner.Name FROM Account LIMIT 1];

        Map<String, Object> fields = new Map<String, Object>();

        Test.startTest();
        RI_RelationshipFieldExtractor.extractOwnerFields(testAccount, fields);
        Test.stopTest();

        System.assert(fields.containsKey('OwnerName'), 'OwnerName field should be populated');
        System.assert(fields.containsKey('OwnerId'), 'OwnerId field should be populated');
        System.assert(fields.containsKey('OwnerUrl'), 'OwnerUrl field should be populated');
        System.assertEquals(testAccount.OwnerId, fields.get('OwnerId'), 'OwnerId should match');
    }

    @IsTest
    static void testExtractProducerFieldsWithNullRelationship() {
        // Create account without Producer using RI_TestUtility
        Account testAccount = RI_TestUtility.createAccount('Test Account No Producer');
        testAccount.VRNA__Primary_Producer__c = null;
        insert testAccount;

        // Query without the relationship field to test fallback behavior
        testAccount = [SELECT Id, VRNA__Primary_Producer__c FROM Account WHERE Id = :testAccount.Id];

        Map<String, Object> fields = new Map<String, Object>();

        Test.startTest();
        RI_RelationshipFieldExtractor.extractProducerFields(testAccount, fields);
        Test.stopTest();

        // When Producer ID is null, no fields should be populated
        System.assert(!fields.containsKey('Producer'), 'Producer field should not be populated when ID is null');
        System.assert(!fields.containsKey('ProducerId'), 'ProducerId field should not be populated when ID is null');
    }

    @IsTest
    static void testExtractAccountManagerFieldsWithNullRelationship() {
        // Create account without Account Manager using RI_TestUtility
        Account testAccount = RI_TestUtility.createAccount('Test Account No AM');
        testAccount.VRNA__Account_Manager__c = null;
        insert testAccount;

        // Query without the relationship field to test fallback behavior
        testAccount = [SELECT Id, VRNA__Account_Manager__c FROM Account WHERE Id = :testAccount.Id];

        Map<String, Object> fields = new Map<String, Object>();

        Test.startTest();
        RI_RelationshipFieldExtractor.extractAccountManagerFields(testAccount, fields);
        Test.stopTest();

        // When Account Manager ID is null, no fields should be populated
        System.assert(
            !fields.containsKey('AccountManager'),
            'AccountManager field should not be populated when ID is null'
        );
        System.assert(
            !fields.containsKey('AccountManagerId'),
            'AccountManagerId field should not be populated when ID is null'
        );
    }
}
