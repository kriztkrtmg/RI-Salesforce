@isTest
private class RI_SendInsuredEmail_TEST {
    @TestSetup
    
    static void setupTestData() {
        
        RI_Crypto_Key__c setting = new RI_Crypto_Key__c();
		setting.Key__c = 'ahQG8T9cIqXGXUw6HmT88E7qu24kYKi4RCjEVqVBoik=';
		insert setting;
        
        // Create test Account
        Account testAccount = new Account(
            Name = 'Test Account',
            Insured_Email__c = true
        );
        insert testAccount;
        
        // Create test Contact
        Contact testContact = new Contact(
            FirstName = 'Test',
            LastName = 'Contact',
            AccountId = testAccount.Id,
            Email = 'test@example.com'
        );
        insert testContact;
        
    }
    
    @isTest
    static void testBatchProcessSuccess() {
        // Ensure OrgWideEmailAddress exists in the org
        List<OrgWideEmailAddress> orgWideEmails = [SELECT Id, Address 
                                                  FROM OrgWideEmailAddress 
                                                  WHERE Address = 'donotreply@renegadeinsurance.com' 
                                                  AND IsVerified = true 
                                                  LIMIT 1];
        
        // Skip test if org-wide email address is not configured
        if(orgWideEmails.isEmpty()) {
            System.debug('Skipping test: Required org-wide email address not found');
            return;
        }
        
        Test.startTest();
        
        // Create and execute batch
        RI_SendInsuredEmail batchJob = new RI_SendInsuredEmail();
        Database.executeBatch(batchJob);
        
        Test.stopTest();
        
        // Verify results
        Account updatedAccount = [SELECT Id, Is_Insured_App_Link_Sent__c, Insured_App_Link__c 
                                FROM Account 
                                WHERE Insured_Email__c = true 
                                LIMIT 1];
        
        System.assertEquals(true, updatedAccount.Is_Insured_App_Link_Sent__c, 
            'Account should be marked as having app link sent');
    }
    
    @isTest
    static void testBatchProcessWithNoEligibleAccounts() {
        // Update test account to be ineligible
        Account testAccount = [SELECT Id FROM Account LIMIT 1];
        testAccount.Insured_Email__c = false;
        update testAccount;
        
        Test.startTest();
        
        RI_SendInsuredEmail batchJob = new RI_SendInsuredEmail();
        Database.executeBatch(batchJob);
        
        Test.stopTest();
        
        // Verify no updates occurred
        Account checkAccount = [SELECT Id, Is_Insured_App_Link_Sent__c 
                              FROM Account 
                              WHERE Id = :testAccount.Id];
        
        System.assertEquals(false, checkAccount.Is_Insured_App_Link_Sent__c, 
            'Account should not be marked as having app link sent');
    }
    
}