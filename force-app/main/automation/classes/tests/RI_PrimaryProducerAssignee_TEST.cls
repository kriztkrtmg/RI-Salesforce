/**
 * @description Test class for RI_PrimaryProducerAssignee
 * @author Binod Mishra
 * @date 2025
 */
@IsTest
private class RI_PrimaryProducerAssignee_TEST {
    @IsTest
    static void testGetAssigneeWithPolicy() {
        // Create test data
        Profile standardProfile = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        User producer = RI_TestUtility.createUser('Producer', 'Test', standardProfile.Id, false);
        producer.Email = 'producer@test.com';
        producer.Username = 'producer@test.com.test';
        producer.Alias = 'prod';
        insert producer;

        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(testAccount.Id, 'Quote', false);
        policy.VRNA__Primary_Producer__c = producer.Id;
        insert policy;

        Map<String, Object> bulkData = new Map<String, Object>{
            'producerUserMap' => new Map<Id, User>{ producer.Id => producer }
        };

        Test.startTest();
        Id result = RI_PrimaryProducerAssignee.getAssignee(policy, bulkData);
        Test.stopTest();

        System.assertEquals(producer.Id, result, 'Should return producer ID');
    }

    @IsTest
    static void testGetAssigneeWithAccount() {
        // Create test data
        Profile standardProfile = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        User producer = RI_TestUtility.createUser('Producer', 'Test', standardProfile.Id, false);
        producer.Email = 'producer@test.com';
        producer.Username = 'producer2@test.com.test';
        producer.Alias = 'prod2';
        insert producer;

        Account account = RI_TestUtility.createAccount('Test Account');
        account.VRNA__Primary_Producer__c = producer.Id;
        insert account;

        Map<String, Object> bulkData = new Map<String, Object>{
            'producerUserMap' => new Map<Id, User>{ producer.Id => producer }
        };

        Test.startTest();
        Id result = RI_PrimaryProducerAssignee.getAssignee(account, bulkData);
        Test.stopTest();

        System.assertEquals(producer.Id, result, 'Should return producer ID');
    }

    @IsTest
    static void testGetAssigneeWithNullProducer() {
        Account account = RI_TestUtility.createAccount('Test Account');
        insert account;

        Map<String, Object> bulkData = new Map<String, Object>();

        Test.startTest();
        Id result = RI_PrimaryProducerAssignee.getAssignee(account, bulkData);
        Test.stopTest();

        System.assertEquals(null, result, 'Should return null when no producer');
    }

    @IsTest
    static void testHousePolicyAssignsToAccountManager() {
        // House policies have no Primary Producer; the task must be assigned to the Account Manager.
        // In-memory record (no DML) — isPolicyRecord checks only the SObjectType, and getAssignee
        // reads fields via getPopulatedFieldsAsMap, so only the set fields are needed.
        Id accountManagerUserId = UserInfo.getUserId();
        VRNA__Policy__c housePolicy = new VRNA__Policy__c(
            VRNA__House__c = true,
            VRNA__Account_Manager__c = accountManagerUserId
        );
        Map<String, Object> bulkData = new Map<String, Object>{
            'accountManagerUserMap' => new Map<Id, User>{ accountManagerUserId => new User(Id = accountManagerUserId) },
            'producerUserMap' => new Map<Id, User>()
        };

        Test.startTest();
        Id assigneeId = RI_PrimaryProducerAssignee.getAssignee(housePolicy, bulkData);
        Test.stopTest();

        System.assertEquals(
            accountManagerUserId,
            assigneeId,
            'House policy task should be assigned to the Account Manager'
        );
    }
}
