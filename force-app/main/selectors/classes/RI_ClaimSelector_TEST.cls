/**
 * @description Test class for RI_ClaimSelector.
 *              Covers getClaimById with positive, not-found, and mocked-data scenarios.
 * @author      Senior Salesforce Engineer
 **/
@isTest
private class RI_ClaimSelector_TEST {
    @TestSetup
    static void setup() {
        Account account = RI_TestUtility.createAccount('Claim Test Account');
        insert account;

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(account.Id, null, false);
        insert policy;

        VRNA__Claims__c claim = new VRNA__Claims__c(VRNA__Account__c = account.Id, VRNA__Policy__c = policy.Id);
        insert claim;
    }

    @isTest
    static void testGetClaimByIdPositive() {
        VRNA__Claims__c claim = [SELECT Id FROM VRNA__Claims__c LIMIT 1];

        Test.startTest();
        List<VRNA__Claims__c> result = RI_ClaimSelector.getClaimById(claim.Id);
        Test.stopTest();

        System.assertEquals(1, result.size(), 'Expected 1 claim by Id');
        System.assertEquals(claim.Id, result[0].Id, 'Claim Id mismatch');
    }

    @isTest
    static void testGetClaimByIdNotFound() {
        RI_ClaimSelector.mockedData = new List<VRNA__Claims__c>();

        Test.startTest();
        List<VRNA__Claims__c> result = RI_ClaimSelector.getClaimById(
            RI_TestUtility.getFakeId(VRNA__Claims__c.SObjectType)
        );
        Test.stopTest();

        System.assertEquals(0, result.size(), 'Expected 0 claims for fake Id');
    }

    @isTest
    static void testGetClaimByIdWithMockedData() {
        Account account = [SELECT Id FROM Account WHERE Name = 'Claim Test Account' LIMIT 1];
        VRNA__Claims__c mockClaim = new VRNA__Claims__c(VRNA__Account__c = account.Id);
        RI_ClaimSelector.mockedData = new List<VRNA__Claims__c>{ mockClaim };

        Test.startTest();
        List<VRNA__Claims__c> result = RI_ClaimSelector.getClaimById(
            RI_TestUtility.getFakeId(VRNA__Claims__c.SObjectType)
        );
        Test.stopTest();

        System.assertEquals(1, result.size(), 'Expected 1 mocked claim');
    }

    @isTest
    static void testGetClaimByIdBulkReturnedViaQuery() {
        Account account = [SELECT Id FROM Account WHERE Name = 'Claim Test Account' LIMIT 1];
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        List<VRNA__Claims__c> claims = new List<VRNA__Claims__c>();
        for (Integer i = 0; i < 10; i++) {
            claims.add(new VRNA__Claims__c(VRNA__Account__c = account.Id, VRNA__Policy__c = policy.Id));
        }
        insert claims;

        Test.startTest();
        List<VRNA__Claims__c> result = RI_ClaimSelector.getClaimById(claims[0].Id);
        Test.stopTest();

        System.assertEquals(1, result.size(), 'Expected 1 claim for the given Id');
        System.assert(Limits.getQueries() < 100, 'Governor limit: queries should stay below 100');
    }
}
