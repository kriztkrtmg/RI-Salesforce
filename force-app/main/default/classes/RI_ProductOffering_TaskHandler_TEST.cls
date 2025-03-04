@isTest
public class RI_ProductOffering_TaskHandler_TEST {
    @testSetup
    private static void setupTestData() {
        // Setup Profile map for user creation
        Map<String, Id> profileMap = new Map<String, Id>();
        for (Profile p : [SELECT Id, Name FROM Profile WHERE Name IN ('RNG Producer', 'RNG Account Manager')]) {
            profileMap.put(p.Name, p.Id);
        }
        // Create Producer and Account Manager users
        User producerUser = RI_TestUtility.createUser('New', 'Producer', profileMap.get('RNG Producer'));
        producerUser.Username = 'produceruser@renegadeinsurance.com';
        producerUser.Email = 'produceruser@renegadeinsurance.com';
        producerUser.Id = null;
        
        User accountManagerUser = RI_TestUtility.createUser('New', 'AccountManager', profileMap.get('RNG Account Manager'));
        accountManagerUser.Username = 'accountManagerUser@renegadeinsurance.com';
        accountManagerUser.Email = 'accountManagerUser@renegadeinsurance.com';
        accountManagerUser.Id = null;
        accountManagerUser.VRNA__Account_Manager__c = true;
        
        insert new List<User>{producerUser, accountManagerUser};
            
            // Create Individual Account
            Account individualAccount = RI_TestUtility.createAccount('Test Individual Account');
        individualAccount.VRNA__Account_Manager__c = accountManagerUser.Id;
        individualAccount.VRNA__Primary_Producer__c = producerUser.Id;
        individualAccount.VRNA__House_Account__c = false;
        insert individualAccount;
        
        // Create Individual Policy
        VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(individualAccount.Id,'Pre-Qualification',false);
        testPolicy.Name = 'Test Policy';
        testPolicy.VRNA__Primary_Producer__c = individualAccount.VRNA__Primary_Producer__c;
        testPolicy.VRNA__Account_Manager__c = individualAccount.VRNA__Account_Manager__c;
        testPolicy.VRNA__Expiration_Date__c = System.today().addDays(60);
        testPolicy.Cross_Sell__c = true;
        testPolicy.Cross_Sell_Source__c = 'Identified Offering';
        testPolicy.VRNA__Policy_Type__c = 'Motorcycle';

        
        insert testPolicy;
        
    }
    
    // Helper method to create a Product Offering with specific fields
    private static Product_Offering__c createProductOffering( id AccountId, id policyId ,String isInsured, Boolean needsInstantQuote,  Date followUpDate) {
        return new Product_Offering__c(
            Master_Account__c = AccountId,
            Cross_Sell_Policy__c = policyId,
            Is_it_currently_Insured__c = isInsured,
            Info_unavailable_needs_instant_quote__c = needsInstantQuote,
            Policy_Type__c = 'Motorcycle',
            Current_Premium__c = 1000,
            Current_Expiration__c = Date.today().addDays(30),
            Remarks__c = 'Test Remarks',
            Interested__c = 'Yes',
            Follow_Up_Date__c = followUpDate);
    }
    @isTest
    static void testCreateTask_CurrentlyInsuredWithExpiration() {
        Id accId = [SELECT Id FROM Account WHERE Name = 'Test Individual Account' LIMIT 1].Id;
        VRNA__Policy__c policy = [SELECT Id from VRNA__Policy__c WHERE  VRNA__Account__c =:accId LIMIT 1];
        
        // Create test Product Offering for "Currently Insured with Expiration" scenario
        Product_Offering__c testOffering = createProductOffering(accId,policy.Id,'Yes', false, null);
        insert testOffering;
        
        
        Test.startTest();
        Task createdTask = RI_ProductOffering_TaskHandler.createTask(testOffering);
        Test.stopTest();
        
        System.debug(policy.Id);
        System.debug(createdTask.WhatId);
        
        // Verify task details
        System.assertEquals(policy.Id, createdTask.WhatId, 'Task should link to policy.');
        System.assertEquals('High', createdTask.Priority, 'Task priority should be High.');
        System.assertEquals(System.today(), createdTask.ActivityDate, 'Task activity date should be today.');
        System.assertEquals(RI_ProductOffering_TaskHandler.CROSS_SELL_RT_ID, createdTask.RecordTypeId, 'Record TypeId should match.');
        System.assert(createdTask.Subject.contains('Cross-Sell Motorcycle'), 'Task subject should include policy type.');
        
    }    
    @isTest
    static void testCreateTask_NeedsInstantQuoteYes() {
        // Create test Product Offering for "Needs Instant Quote Yes" scenario
        Id accId = [SELECT Id FROM Account WHERE Name = 'Test Individual Account' LIMIT 1].Id;
        VRNA__Policy__c policy = [SELECT Id,VRNA__Primary_Producer__c from VRNA__Policy__c WHERE  VRNA__Account__c =:accId LIMIT 1];
        
        Product_Offering__c testOffering = createProductOffering(accId,policy.Id,'Yes', true, null);
        insert testOffering;
        
        Test.startTest();
        Task createdTask = RI_ProductOffering_TaskHandler.createTask(testOffering);
        Test.stopTest();
        
        // Verify task details
        System.assertEquals(policy.Id, createdTask.WhatId, 'Task should link to policy.');
        System.assertEquals('High', createdTask.Priority, 'Task priority should be High.');
        System.assertEquals(System.today(), createdTask.ActivityDate, 'Task activity date should be today.');
        System.assertEquals(RI_ProductOffering_TaskHandler.CROSS_SELL_RT_ID, createdTask.RecordTypeId, 'Record TypeId should match.');
        System.assert(createdTask.Subject.contains('Cross-Sell Motorcycle'), 'Task subject should include policy type.');
        
        
    }
    @isTest
    static void testCreateTask_NeedsInstantQuoteMaybe() {
        // Create test Product Offering for "Needs Instant Quote Yes" scenario
        Id accId = [SELECT Id FROM Account WHERE Name = 'Test Individual Account' LIMIT 1].Id;
        VRNA__Policy__c policy = [SELECT Id,VRNA__Primary_Producer__c from VRNA__Policy__c WHERE  VRNA__Account__c =:accId LIMIT 1];
        
        Product_Offering__c testOffering = createProductOffering(accId,policy.Id,'Maybe', true, null);
        insert testOffering;
        
        Test.startTest();
        Task createdTask = RI_ProductOffering_TaskHandler.createTask(testOffering);
        Test.stopTest();
        
        // Verify task details
        System.assertEquals(policy.Id, createdTask.WhatId, 'Task should link to policy.');
        System.assertEquals('High', createdTask.Priority, 'Task priority should be High.');
        System.assertEquals(System.today(), createdTask.ActivityDate, 'Task activity date should be today.');
        System.assertEquals(RI_ProductOffering_TaskHandler.CROSS_SELL_RT_ID, createdTask.RecordTypeId, 'Record TypeId should match.');
        System.assert(createdTask.Subject.contains('Cross-Sell Motorcycle'), 'Task subject should include policy type.');
    }
    @isTest
    static void testCreateTask_NotInsuredWithFollowUpDate() {
        // Create test Product Offering for "Not Insured with Follow-up Date" scenario
        Id accId = [SELECT Id FROM Account WHERE Name = 'Test Individual Account' LIMIT 1].Id;
        VRNA__Policy__c policy = [SELECT Id, VRNA__Primary_Producer__c FROM VRNA__Policy__c WHERE VRNA__Account__c = :accId LIMIT 1];
        
        
        // Create the Product Offering with the follow-up date
        Product_Offering__c testOffering = createProductOffering(accId, policy.Id, 'No', false, Date.today().addDays(10));
        insert testOffering;
        
        Test.startTest();
        Task createdTask = RI_ProductOffering_TaskHandler.createTask(testOffering);
        Test.stopTest();
        
        // Verify task details
        System.assertEquals(policy.Id, createdTask.WhatId, 'Task should link to policy.');
        System.assertEquals('Normal', createdTask.Priority, 'Task priority should be Normal.');
        //System.assertEquals(Date.today().addDays(10), createdTask.ActivityDate, 'Task activity date should match the follow-up date.');
        System.assertEquals(RI_ProductOffering_TaskHandler.CROSS_SELL_RT_ID, createdTask.RecordTypeId, 'Record TypeId should match.');
        System.assert(createdTask.Description.contains('Client is not insured! - Please follow-up with a'), 'Task description should match the scenario.');
    }
    @isTest
    static void testCreateTask_NotInsuredNeedsInstantQuote() {
        // Create test Product Offering for "Not Insured Needs Instant Quote" scenario
        Id accId = [SELECT Id FROM Account WHERE Name = 'Test Individual Account' LIMIT 1].Id;
        VRNA__Policy__c policy = [SELECT Id,VRNA__Primary_Producer__c from VRNA__Policy__c WHERE  VRNA__Account__c =:accId LIMIT 1];
        Product_Offering__c testOffering = createProductOffering(accId,policy.Id,'No', true, null);
        insert testOffering;
        
        
        Test.startTest();
        Task createdTask = RI_ProductOffering_TaskHandler.createTask(testOffering);
        Test.stopTest();
        
        // Verify task details
        System.assertEquals(policy.Id, createdTask.WhatId, 'Task should link to policy.');
        System.assertEquals('Normal', createdTask.Priority, 'Task priority should be Normal.');
        System.assertEquals(System.today(), createdTask.ActivityDate, 'Task activity date should be today.');
        System.assert(createdTask.Description.contains('Client is not insured! - Instantly Follow Today '), 'Task description should match the scenario.');
        System.assertEquals(RI_ProductOffering_TaskHandler.CROSS_SELL_RT_ID, createdTask.RecordTypeId, 'Record TypeId should match.');
    }
    @isTest
    static void testCreateTask_MaybeInsuredWithFollowUpDate() {
        // Create test Product Offering for "Maybe Insured with Follow-up Date" scenario
        Id accId = [SELECT Id FROM Account WHERE Name = 'Test Individual Account' LIMIT 1].Id;
        VRNA__Policy__c policy = [SELECT Id,VRNA__Primary_Producer__c from VRNA__Policy__c WHERE  VRNA__Account__c =:accId LIMIT 1];
        Product_Offering__c testOffering = createProductOffering(accId,policy.Id,'Maybe', false, Date.today().addDays(10));
        insert testOffering;
        
       
        Test.startTest();
        Task createdTask = RI_ProductOffering_TaskHandler.createTask(testOffering);
        Test.stopTest();
        
        // Verify task details
        System.assertEquals(policy.Id, createdTask.WhatId, 'Task should link to policy.');
        System.assertEquals('Normal', createdTask.Priority, 'Task priority should be Normal.');
        //System.assertEquals(Date followUpDate = Date.today().addDays(10), createdTask.ActivityDate, 'Task activity date should match the follow-up date.');
        System.assert(createdTask.Description.contains('Please follow-up with a'), 'Task description should match the scenario.');
        System.assertEquals(RI_ProductOffering_TaskHandler.CROSS_SELL_RT_ID, createdTask.RecordTypeId, 'Record TypeId should match.');
        
    }     
    
    @isTest
    static void testSendEmailToProducer() {
        // Query test data
        Id accId = [SELECT Id FROM Account WHERE Name = 'Test Individual Account' LIMIT 1].Id;
        VRNA__Policy__c policy = [SELECT Id,VRNA__Primary_Producer__c from VRNA__Policy__c WHERE  VRNA__Account__c =:accId LIMIT 1];
        
        Product_Offering__c testOffering = createProductOffering(accId,policy.Id,'Maybe', true, null);
        insert testOffering;
        User testProducer = [SELECT Id, Email FROM User WHERE Email = 'produceruser@renegadeinsurance.com' LIMIT 1];
        
        // Create a test Task
        Task testTask = new Task(
            Subject = 'Test Task for Cross sell',
            Priority = 'High',
            ActivityDate = System.today(),
            Description = 'Test Description',
            RecordTypeId = RI_ProductOffering_TaskHandler.CROSS_SELL_RT_ID);
        
        Test.startTest();
        RI_ProductOffering_TaskHandler.sendEmailToProducer(testProducer.Email, 'Test Producer', testOffering, testTask);
        Test.stopTest();
        
        // Verify that an email was sent
        System.assertEquals(1, Limits.getEmailInvocations(), 'Expected one email to be sent.');
    }
    
    @isTest
    static void testSendEmailToProducer_ErrorHandling() {
        // Arrange: Create test data
        Id accId = [SELECT Id FROM Account WHERE Name = 'Test Individual Account' LIMIT 1].Id;
        VRNA__Policy__c policy = [SELECT Id, VRNA__Primary_Producer__c FROM VRNA__Policy__c WHERE VRNA__Account__c = :accId LIMIT 1];
        
        Product_Offering__c testOffering = createProductOffering(accId, policy.Id, 'Maybe', true, null);
        insert testOffering;
        
        // Create a test task with missing required fields to trigger an exception
        Task testTask = new Task(
            Subject = 'Test Task for Cross sell',
            Priority = 'High',
            ActivityDate = System.today(),
            Description = 'Test Description',
            RecordTypeId = RI_ProductOffering_TaskHandler.CROSS_SELL_RT_ID);
        
        Test.startTest();
        try {
            RI_ProductOffering_TaskHandler.sendEmailToProducer(null, 'Test Producer', testOffering, testTask); 
        } catch (Exception e) {
            System.assert(e.getMessage().contains('Error sending email'), 'Expected error message in logs');
        }
        Test.stopTest();
    }  
}