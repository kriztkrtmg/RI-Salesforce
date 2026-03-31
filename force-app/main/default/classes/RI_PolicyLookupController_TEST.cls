/**
 * @description Test class for RI_PolicyLookupController
 * @author Renegade Engineering
 **/
@IsTest
private class RI_PolicyLookupController_TEST {
    @TestSetup
    static void setupData() {
        Account acc = new Account(
            Name = 'Test Account',
            RecordTypeId = RI_TestUtility.INDIVIDUAL_ACCOUNT_SUSPECT_PROSPECT
        );
        insert acc;

        VRNA__Policy__c policy = new VRNA__Policy__c(
            VRNA__Account__c = acc.Id,
            RecordTypeId = RI_TestUtility.POLICY_PERSONAL_RT_ID
        );
        insert policy;
    }

    @IsTest
    static void testGetPoliciesByAccountId_ValidAccount() {
        Account acc = [SELECT Id FROM Account LIMIT 1];

        Test.startTest();
        List<VRNA__Policy__c> policies = RI_PolicyLookupController.getPoliciesByAccountId(acc.Id);
        Test.stopTest();

        System.assertNotEquals(null, policies, 'Policies list should not be null');
        System.assertEquals(1, policies.size(), 'Should return one policy');
    }

    @IsTest
    static void testGetPoliciesByAccountId_NoResults() {
        // Use an Account ID that has no policies
        Account accWithNoPolicies = new Account(
            Name = 'No Policy Account',
            RecordTypeId = RI_TestUtility.INDIVIDUAL_ACCOUNT_SUSPECT_PROSPECT
        );
        insert accWithNoPolicies;

        Test.startTest();
        List<VRNA__Policy__c> policies = RI_PolicyLookupController.getPoliciesByAccountId(accWithNoPolicies.Id);
        Test.stopTest();

        System.assertNotEquals(null, policies, 'Policies list should not be null');
        System.assertEquals(0, policies.size(), 'Should return no policies');
    }

    @IsTest
    static void testGetPoliciesByAccountId_NullId() {
        Test.startTest();
        try {
            RI_PolicyLookupController.getPoliciesByAccountId(null);
            System.assert(false, 'Expected AuraHandledException');
        } catch (AuraHandledException e) {
            System.assert(e.getMessage().contains('Account ID is required'), 'Should throw account ID required error');
        }
        Test.stopTest();
    }
}
