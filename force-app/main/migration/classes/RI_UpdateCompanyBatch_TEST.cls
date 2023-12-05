@IsTest
private class RI_UpdateCompanyBatch_TEST {

    @IsTest
    static void testBatchExecution() {
        // Create test data for Partner__c and Account objects with Legacy_CompanyId__c and Legacy_AccountId__c values

        List<Partner__c> testPartners = new List<Partner__c>();
        
        Partner__c partner1 = RI_TestUtility.createPartner();
        partner1.Legacy_CompanyId__c = 'LegacyCompanyId1';
            
        Partner__c partner2 = RI_TestUtility.createPartner();
        partner2.Legacy_CompanyId__c = 'LegacyCompanyId2';
    
        testPartners.add(partner1);
        testPartners.add(partner2);

        insert testPartners;

        List<Account> testAccounts = new List<Account>();
        Account account1 = RI_TestUtility.createAccount('TestAccount1');
        account1.Legacy_AccountId__c = 'LegacyCompanyId1';
        testAccounts.add(account1);
        
        Account account2 = RI_TestUtility.createAccount('TestAccount2');
        account2.Legacy_AccountId__c = 'LegacyCompanyId2';
        testAccounts.add(account2);
        
        insert testAccounts;
        
		Test.startTest();
        // Create an instance of the batch class
        RI_UpdateCompanyBatch batchInstance = new RI_UpdateCompanyBatch();
        // Start the batch job
        Database.executeBatch(batchInstance);
        
        Test.stopTest();
        
        // Query and verify the results after batch execution
        List<Partner__c> updatedPartners = [SELECT Id, Company__c FROM Partner__c];
        System.assertEquals(testAccounts[0].Id, updatedPartners[0].Company__c, 'Company__c not updated correctly for the partner');

    }
}
