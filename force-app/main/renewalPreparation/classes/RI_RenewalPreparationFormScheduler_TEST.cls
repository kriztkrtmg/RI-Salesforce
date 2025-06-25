@isTest
public class RI_RenewalPreparationFormScheduler_TEST {
    @testSetup
    static void setup() {
        // Create a test Use
        Id profileId = [SELECT Id FROM Profile WHERE Name = 'RNG Producer'].Id;

        User user = RI_TestUtility.createUser('User1Test', 'User1Test', profileId);
        user.Id = null;
        user.Username = '11.test.user.11@yopmail.com';
        user.Email = '11.test.user.1@yopmail.com';
        insert user;

        // Create a test Account associated with the User
        Account account = RI_TestUtility.createAccount('Test Account');
        account.VRNA__Producers_User_Record__c = user.Id;
        insert account;

        // Create a test Contact associated with the Account
        Contact contact = RI_TestUtility.createContact();
        contact.AccountId = account.Id;
        insert contact;

        OrgWideEmailAddress[] addresses = [SELECT Id, Address FROM OrgWideEmailAddress LIMIT 1];

        // Create an Account Manager (User)
        User accountManager = RI_TestUtility.createUser('Test', 'User', profileId);
        accountManager.Username = 'test.test@renegadeinsurance.com.test';
        accountManager.Email = addresses[0].Address;
        accountManager.VRNA__Account_Manager__c = true;
        accountManager.Id = null;
        insert accountManager;

        // Create a test policy
        VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(account.Id, null, false);
        testPolicy.VRNA__Expiration_Date__c = Date.today().addDays(90);
        testPolicy.VRNA__Account_Manager__c = accountManager.Id;
        testPolicy.VRNA__Agency__c = null;
        testPolicy.VRNA__Branch__c = null;
        testPolicy.RecordTypeId = Schema.SObjectType.VRNA__Policy__c.getRecordTypeInfosByDeveloperName()
            .get('Written_P_and_C')
            .getRecordTypeId();
        testPolicy.VRNA__Department__c = 'Commercial';
        testPolicy.VRNA__Policy_Type__c = 'Commercial Fire';
        testPolicy.Id = null;
        insert testPolicy;

        VRNA__Policy__c testPolicy2 = RI_TestUtility.createPolicy(account.Id, null, false);
        testPolicy2.VRNA__Expiration_Date__c = Date.today().addDays(180);
        testPolicy2.VRNA__Account_Manager__c = accountManager.Id;
        testPolicy2.VRNA__Agency__c = null;
        testPolicy2.VRNA__Branch__c = null;
        testPolicy2.RecordTypeId = Schema.SObjectType.VRNA__Policy__c.getRecordTypeInfosByDeveloperName()
            .get('Written_P_and_C')
            .getRecordTypeId();
        testPolicy2.VRNA__Department__c = 'Commercial';
        testPolicy2.VRNA__Policy_Type__c = 'Commercial Fire';
        testPolicy2.Id = null;
        insert testPolicy2;

        testPolicy.VRNA__Superseded_By__c = testPolicy2.Id;
        update testPolicy;
    }

    @isTest
    static void testCreateAgentAcquisitionOutreachForm() {
        // Retrieve the test Account
        VRNA__Policy__c testPolicy = [
            SELECT Id, VRNA__Department__c, VRNA__Policy_Type__c, VRNA__Superseded_By__c
            FROM VRNA__Policy__c
            WHERE VRNA__Superseded_By__c != NULL
            LIMIT 1
        ];

        // Call the private method indirectly by invoking getOrCreateAgentAcquisitionOutreachForm
        Test.startTest();
        RI_RenewalPreparationFormScheduler obj = new RI_RenewalPreparationFormScheduler();
        obj.execute(null);
        Test.stopTest();

        // Assert that an Outreach__c record was created
        Outreach__c createdOutreach = [
            SELECT Id, Account__c, Contact__c, Product_Type__c, Insurance_Type__c, FlowType__c
            FROM Outreach__c
            WHERE Policy__c = :testPolicy.VRNA__Superseded_By__c
        ];

        System.assertNotEquals(null, createdOutreach, 'Outreach record should have been created');
        System.assertEquals('RENEWAL_PREPARATION', createdOutreach.Product_Type__c, 'Product_Type__c should match');
        System.assertEquals(
            testPolicy.VRNA__Department__c,
            createdOutreach.Insurance_Type__c,
            'Insurance_Type__c should match'
        );
        System.assertEquals('RENEWAL_PREPARATION', createdOutreach.FlowType__c, 'FlowType__c should match');
    }
}
