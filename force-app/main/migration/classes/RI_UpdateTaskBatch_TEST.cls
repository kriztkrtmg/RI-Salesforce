@isTest
private class RI_UpdateTaskBatch_TEST {

    @isTest
    static void testBatchExecution() {
        
        Contact legacyContact = RI_TestUtility.createContact();
        legacyContact.Email = 'legacycontact@renegadeinsurance.com';
        legacyContact.Phone = '8882223434';
        insert legacyContact;

        // Create test data for related objects (Contact, Account, VRNA__Policy__c, Partner__c)
        Contact testContact = RI_TestUtility.createContact();
        testContact.Legacy_ContactId__c = legacyContact.Id;
        insert testContact;

        Account testAccount = new Account(Name='Test Account', Legacy_AccountId__c = 'Test_Account');
        insert testAccount;

        VRNA__Policy__c testPolicy = new VRNA__Policy__c(
            Legacy_PolicyId__c = '006LegacyPolicy' );
        testPolicy.VRNA__Account__c = testAccount.Id;
        //testPolicy.VRNA__Policy_Type__c = 'Flood';
        insert testPolicy;

        Partner__c testPartner = new Partner__c(Legacy_PartnerId__c = 'a1f1234567890abcde');
        insert testPartner;

        // Create test data for Task records with Legacy_WhoId__c or Legacy_WhatId__c
        Task accountTask = new Task(Legacy_WhoId__c = testContact.Legacy_ContactId__c, Legacy_WhatId__c = testAccount.Legacy_AccountId__c);
        accountTask.Email_Sent__c = 'No';
        accountTask.Called_Insured__c = 'No';
        insert accountTask;

        Task policyTask = new Task(Legacy_WhatId__c = testPolicy.Legacy_PolicyId__c);
        policyTask.Email_Sent__c = 'No';
        policyTask.Called_Insured__c = 'No';
        insert policyTask;

        Task partnerTask = new Task(Legacy_WhatId__c = testPartner.Legacy_PartnerId__c);
        partnerTask.Email_Sent__c = 'No';
        partnerTask.Called_Insured__c = 'No';
        insert partnerTask;


        // Run the batch
        Test.startTest();
        RI_UpdateTaskBatch batch = new RI_UpdateTaskBatch();
        Database.executeBatch(batch);
        Test.stopTest();

        // Query the tasks after batch execution and assert the changes
        Task updatedAccountTask = [SELECT Id, WhoId, WhatId FROM Task WHERE Id = :accountTask.Id LIMIT 1];
        Task updatedPolicyTask = [SELECT Id, WhatId FROM Task WHERE Id = :policyTask.Id LIMIT 1];
        Task updatedPartnerTask = [SELECT Id, WhatId FROM Task WHERE Id = :partnerTask.Id LIMIT 1];

        System.assertEquals(testContact.Id, updatedAccountTask.WhoId, 'WhoId should be updated based on Contact.Legacy_ContactId__c');
        System.assertEquals(testPolicy.Id, updatedPolicyTask.WhatId, 'WhatId should be updated based on VRNA__Policy__c.Legacy_PolicyId__c');
        System.assertEquals(testPartner.Id, updatedPartnerTask.WhatId, 'WhatId should be updated based on Partner__c.Legacy_PartnerId__c');
    }
}