@isTest
public class RI_PolicyPipelineExtractor_TEST {
    @testSetup
    static void setupTestData() {
        // Create test Account
        Account testAccount;
        testAccount = RI_TestUtility.createAccount('TestAccount One');
		testAccount.VRNA__First_Name__c = 'TestAccount';
		testAccount.VRNA__Last_Name__c = 'One';
		testAccount.VRNA__Email__c = 'testaccount.one@example.com';
		testAccount.Phone = '7776665555';

        insert testAccount;

        // Create test Record Types
        RecordType prospectivePL = [SELECT Id FROM RecordType WHERE DeveloperName = 'Prospective_PL' LIMIT 1];
        RecordType prospectivePC = [SELECT Id FROM RecordType WHERE DeveloperName = 'Prospective_P_C' LIMIT 1];

        // Create test Policies for positive cases
        List<VRNA__Policy__c> policies = new List<VRNA__Policy__c>();

        policies.add(new VRNA__Policy__c(
		    VRNA__Policy_Type__c = 'Homeowners',
            VRNA__Status__c = 'Pre-Qualification',
            VRNA__Effective_Date__c = System.today().addDays(10),
            VRNA__Initial_Premium_Amount__c = 1000,
            VRNA__Account__c = testAccount.Id,
            RecordTypeId = prospectivePL.Id,
            Cross_Sell__c = false,
            CCV_Policy__c = false
        ));
        policies.add(new VRNA__Policy__c(
		    VRNA__Policy_Type__c = 'Flood',
            VRNA__Status__c = 'Quoting',
            VRNA__Effective_Date__c = System.today().addDays(20),
            VRNA__Initial_Premium_Amount__c = 2000,
            VRNA__Account__c = testAccount.Id,
            RecordTypeId = prospectivePC.Id,
            Cross_Sell__c = true,
            CCV_Policy__c = false
        ));
        policies.add(new VRNA__Policy__c(
		    VRNA__Policy_Type__c = 'Yacht',
            VRNA__Status__c = 'Not Written (Not Sold)',
            VRNA__Effective_Date__c = System.today().addDays(30),
            VRNA__Initial_Premium_Amount__c = 3000,
            VRNA__Account__c = testAccount.Id,
            RecordTypeId = prospectivePL.Id,
            VRNA__Next_X_Date__c = System.today().addDays(5),
            CCV_Policy__c = false
        ));
        insert policies;
    }

    @isTest
    static void testGetPolicyPipelineData() {
        Test.startTest();
        List<VRNA__Policy__c> policies = RI_PolicyPipelineExtractor.getPolicyPipelineData(10, 0);
        Test.stopTest();

        // Assertions
        System.assertNotEquals(null, policies, 'Policies should not be null');
        System.assertEquals(3, policies.size(), 'There should be 3 policies returned');
        System.assertEquals('Fresh', policies[0].Tag__c, 'First policy should have the tag "Fresh"');
        System.assertEquals('Cross-sell', policies[1].Tag__c, 'Second policy should have the tag "Cross-sell"');
        System.assertEquals('Win-back', policies[2].Tag__c, 'Third policy should have the tag "Win-back"');
    }

    @isTest
    static void testGetPolicyPipelineCount() {
        Test.startTest();
        Integer count = RI_PolicyPipelineExtractor.getPolicyPipelineCount();
        Test.stopTest();

        // Assertions
        System.assertEquals(3, count, 'The total count of policies should be 3');
    }
    @isTest
    static void testGroupAndFlattenByTag() {
        // Create a list of policies to test the grouping and flattening logic
        List<VRNA__Policy__c> policies = [
            SELECT Id, Tag__c
            FROM VRNA__Policy__c
            WHERE Tag__c IN ('Fresh', 'Cross-sell', 'Win-back')
        ];

        Test.startTest();
        List<VRNA__Policy__c> groupedPolicies = RI_PolicyPipelineExtractor.groupAndFlattenByTag(policies);

        Test.stopTest();

        // Assertions
        System.assertNotEquals(null, groupedPolicies, 'Grouped policies should not be null');
        System.assertEquals(3, groupedPolicies.size(), 'There should be 3 grouped policies');
        System.assertEquals('Fresh', groupedPolicies[0].Tag__c, 'First grouped policy should have the tag "Fresh"');
        System.assertEquals('Cross-sell', groupedPolicies[1].Tag__c, 'Second grouped policy should have the tag "Cross-sell"');
        System.assertEquals('Win-back', groupedPolicies[2].Tag__c, 'Third grouped policy should have the tag "Win-back"');
    }
}