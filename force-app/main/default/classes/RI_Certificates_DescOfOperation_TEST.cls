@isTest
public class RI_Certificates_DescOfOperation_TEST {
    @TestVisible
    static final Id CUSTOMER = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get('Individual_Account_Customer').getRecordTypeId();
    
	@isTest
    static void testBatch() {
        User csrUser = RI_TestUtility.createAdminUser();
        
        System.runAs(csrUser) {
                
            // Create some certificates with the required conditions
            Account testAccount = RI_TestUtility.createAccount('testAccount');
            testAccount.RecordTypeId = CUSTOMER;
            insert testAccount;
            
            VRNA__Certificates_Evidence__c testCertificate = RI_TestUtility.createCertificate(testAccount.Id);
            insert testCertificate;
                            
            Test.startTest();
            // Execute the batch
            RI_Certificates_DescOfOperation batchInstance = new RI_Certificates_DescOfOperation(new Map<Id, String>{testCertificate.Id => 'This is the test description'});
            Database.executeBatch(batchInstance);
            Test.stopTest();
    
            // Verify that the description of operstions were updated correctly
            VRNA__Certificates_Evidence__c updatedCertificate = [SELECT Id, VRNA__Description_of_Operations_Property__c FROM VRNA__Certificates_Evidence__c WHERE Id =: testCertificate.Id];
            System.assertEquals(updatedCertificate.VRNA__Description_of_Operations_Property__c, 'This is the test description', 'Success');
    
        }
    }
}