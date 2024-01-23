@isTest
public class RI_PolicyIssuingBillingBatch_TEST {
    @TestVisible
    static final Id COMPANY = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get('Carrier_Broker_Billing_Company').getRecordTypeId();
	
    @isTest
    static void testBatch() {
        User adminUser = RI_TestUtility.createAdminUser();
        
        System.runAs(adminUser) {
                
            // Create account
            Account testAccount = RI_TestUtility.createAccount('testCarrier');
            insert testAccount;

            // Create testIssuingCarrier
            Account testIssuingCarrier = RI_TestUtility.createAccount('testIssuingCarrier');
            testIssuingCarrier.VRNA__Issuing_Carrier__c = true;
            testIssuingCarrier.RecordTypeId = COMPANY;
            insert testIssuingCarrier;

            // Create testBillingCarrier
            Account testBillingCarrier = RI_TestUtility.createAccount('testBillingCarrier');
            testBillingCarrier.VRNA__Billing_Company__c = true;
            testBillingCarrier.RecordTypeId = COMPANY;
            insert testBillingCarrier;
            
			// Create Policy
            VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, null, false);
            testPolicy.VRNA__Issuing_Carrier__c = testIssuingCarrier.Id;
            testPolicy.VRNA__Billing_Company__c = testBillingCarrier.Id;
            insert testPolicy;
            
            Test.startTest();
            // Execute the batch
            RI_PolicyIssuingBillingBatch batchInstance = new RI_PolicyIssuingBillingBatch(new Map<Id, List<Id>>{testPolicy.Id => new List<Id>{testIssuingCarrier.Id, testBillingCarrier.Id}});
            Database.executeBatch(batchInstance);
            Test.stopTest();
    
            // Verify that the issuing and billing companies were updated correctly
            VRNA__Policy__c updatedPolicy = [SELECT Id, VRNA__Issuing_Carrier__c, VRNA__Billing_Company__c FROM VRNA__Policy__c WHERE Id =: testPolicy.Id];
            System.assertEquals(updatedPolicy.VRNA__Issuing_Carrier__c, testIssuingCarrier.Id, 'Success Updating Issuing Company');
            System.assertEquals(updatedPolicy.VRNA__Billing_Company__c, testBillingCarrier.Id, 'Success Updating Billing Company');
    
        }
    }
}