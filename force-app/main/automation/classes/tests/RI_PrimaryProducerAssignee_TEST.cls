/**
 * @description Test class for RI_PrimaryProducerAssignee
 * @author Binod Mishra
 */
@IsTest
private class RI_PrimaryProducerAssignee_TEST {
    @IsTest
    static void testGetAssigneeWithPolicy() {
        // Create test data
        User producer = new User(
            FirstName = 'Producer',
            LastName = 'Test',
            Email = 'producer@test.com',
            Username = 'producer@test.com.test',
            Alias = 'prod',
            TimeZoneSidKey = 'America/New_York',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ProfileId = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1]
            .Id
        );
        insert producer;

        Account testAccount = new Account(Name = 'Test Account');
        insert testAccount;

        VRNA__Policy__c policy = new VRNA__Policy__c(
            VRNA__Account__c = testAccount.Id,
            VRNA__Primary_Producer__c = producer.Id
        );
        insert policy;

        Map<String, Object> bulkData = new Map<String, Object>{
            'users' => new Map<String, Object>{ producer.Id => new Map<String, Object>{ 'IsActive' => true } }
        };

        Test.startTest();
        Id result = RI_PrimaryProducerAssignee.getAssignee(policy, bulkData);
        Test.stopTest();

        System.assertEquals(producer.Id, result, 'Should return producer ID');
    }

    @IsTest
    static void testGetAssigneeWithAccount() {
        // Create test data
        User producer = new User(
            FirstName = 'Producer',
            LastName = 'Test',
            Email = 'producer@test.com',
            Username = 'producer2@test.com.test',
            Alias = 'prod2',
            TimeZoneSidKey = 'America/New_York',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ProfileId = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1]
            .Id
        );
        insert producer;

        Account account = new Account(Name = 'Test Account', VRNA__Primary_Producer__c = producer.Id);
        insert account;

        Map<String, Object> bulkData = new Map<String, Object>{
            'users' => new Map<String, Object>{ producer.Id => new Map<String, Object>{ 'IsActive' => true } }
        };

        Test.startTest();
        Id result = RI_PrimaryProducerAssignee.getAssignee(account, bulkData);
        Test.stopTest();

        System.assertEquals(producer.Id, result, 'Should return producer ID');
    }

    @IsTest
    static void testGetAssigneeWithNullProducer() {
        Account account = new Account(Name = 'Test Account');
        insert account;

        Map<String, Object> bulkData = new Map<String, Object>();

        Test.startTest();
        Id result = RI_PrimaryProducerAssignee.getAssignee(account, bulkData);
        Test.stopTest();

        System.assertEquals(null, result, 'Should return null when no producer');
    }
}
