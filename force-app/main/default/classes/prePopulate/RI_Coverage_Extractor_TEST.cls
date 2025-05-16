@SuppressWarnings('PMD.AvoidHardcodingId')
@isTest
public class RI_Coverage_Extractor_TEST {
    
    @TestSetup
    static void setupTestData() {
        Account account = RI_TestUtility.createAccount('Test Account');
        insert account;

        VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(account.Id, null, false);
        insert testPolicy;

        VRNA__PL_Coverage_Options__c plCoverage = new VRNA__PL_Coverage_Options__c();
        plCoverage.VRNA__Policy__c = testPolicy.Id;
        plCoverage.VRNA__Medical_Expenses_Each_Person__c = 100000;
        plCoverage.VRNA__Bodily_Injury_Liability_Each_Person__c = 100000;
        plCoverage.VRNA__Bodily_Injury_Liability_Each_Accident__c = 100000;
        insert plCoverage;
    }
    
    @isTest
    static void testGetCoverageValuesSuccess() {
        // Get the test policy ID
        VRNA__Policy__c testPolicy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];
        
        Test.startTest();
        Map<String, String> coverageValues = RI_Coverage_Extractor.getCoverageValues(testPolicy.Id);
        Test.stopTest();
        
        // Verify the results
        System.assertNotEquals(null, coverageValues, 'Coverage values should not be null');
        System.assert(!coverageValues.isEmpty(), 'Coverage values should not be empty');
        
        System.assert(coverageValues.containsKey('VRNA__Medical_Expenses_Each_Person__c'), 'Should contain VRNA__Medical_Expenses_Each_Person__c field');
        System.assert(!coverageValues.containsKey('VRNA__Income_Loss_Each_Person__c'), 'Should not contain VRNA__Income_Loss_Each_Person__c field');
    }
    
    @isTest
    static void testGetCoverageValuesInvalidPolicyId() {
        Test.startTest();
        Map<String, String> coverageValues = RI_Coverage_Extractor.getCoverageValues('001000000000000');
        Test.stopTest();
        
        // Verify the results for invalid policy ID
        System.assertNotEquals(null, coverageValues, 'Coverage values should not be null');
        System.assertEquals(0, coverageValues.size(), 'Coverage values should be empty for invalid policy ID');
    }
    
} 