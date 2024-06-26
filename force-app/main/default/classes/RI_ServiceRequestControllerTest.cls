@IsTest
private class RI_ServiceRequestControllerTest {
    
    @TestSetup
    static void setupTestData() {
        // Create test policy
        VRNA__Policy__c testPolicy = new VRNA__Policy__c(Name = 'Test Policy');
        insert testPolicy;
        
        // Create test queue
        Group testQueue = new Group(Name = 'CSR New Queue', DeveloperName = 'CSR_New_Queue', Type = 'Queue');
        insert testQueue;
        
        // Create test user for Account Manager
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User'];
        User testUser = new User(
            Alias = 'tuser',
            Email = 'testuser@testorg.com',
            EmailEncodingKey = 'UTF-8',
            LastName = 'Testing',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            ProfileId = p.Id,
            TimeZoneSidKey = 'America/Los_Angeles',
            UserName = 'testuser@testorg.com'
        );
        insert testUser;
        
        // Update policy with Account Manager
        testPolicy.VRNA__Account_Manager__c = testUser.Id;
        update testPolicy;
    }
    
    @IsTest
    static void testGetRecordById() {
        VRNA__Policy__c testPolicy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];
        
        Test.startTest();
        VRNA__Policy__c result = RI_ServiceRequestController.getRecordById(testPolicy.Id);
        Test.stopTest();
        
        System.assertNotEquals(null, result, 'testGetRecordById failure for result');
        System.assertEquals(testPolicy.Id, result.Id ,  'testGetRecordById failure for Policy ID');
    }
    
    @IsTest
    static void testGetQueueId() {
        Test.startTest();
        Id queueId = RI_ServiceRequestController.getQueueId();
        Test.stopTest();
        
        System.assertNotEquals(null, queueId,  'testGetQueueId failure for QueueId');
    }
    
    @IsTest
    static void testCreateServiceRequest() {
        VRNA__Policy__c testPolicy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];
        
        RI_ServiceRequestHelper testRequest = new RI_ServiceRequestHelper();
        testRequest.policyId = testPolicy.Id;
        testRequest.serviceRequestType = 'Cancellation';
        testRequest.subType = 'Insured Request';
        testRequest.details = 'Test details';
        
        Test.startTest();
        RI_ServiceRequestController.createServiceRequest(testRequest);
        Test.stopTest();
        
        List<Task> createdTasks = [SELECT Id, Subject, Type, OwnerId FROM Task WHERE WhatId = :testPolicy.Id];
        System.assertEquals(1, createdTasks.size(), 'testCreateServiceRequest Failure for Task Count');
        System.assertEquals('SR - Cancellation/Insured Request : Test Policy', createdTasks[0].Subject,'testCreateServiceRequest Failure for Subject' );
        System.assertEquals('Service Request - Cancellation', createdTasks[0].Type, 'testCreateServiceRequest Failure for Task Type');
    }
    
    @IsTest
    static void testCreateServiceRequestWithCSRQueue() {
        VRNA__Policy__c testPolicy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];
        
        RI_ServiceRequestHelper testRequest = new RI_ServiceRequestHelper();
        testRequest.policyId = testPolicy.Id;
        testRequest.serviceRequestType = 'Billing Inquiry';
        testRequest.subType = 'N/A';
        testRequest.details = 'Test details';
        
        Test.startTest();
        RI_ServiceRequestController.createServiceRequest(testRequest);
        Test.stopTest();
        
        List<Task> createdTasks = [SELECT Id, Subject, Type, OwnerId FROM Task WHERE WhatId = :testPolicy.Id];
        System.assertEquals(1, createdTasks.size(), 'testCreateServiceRequestWithCSRQueue Failure for Task Count');
        System.assertEquals('SR - Billing Inquiry : Test Policy', createdTasks[0].Subject, 'testCreateServiceRequestWithCSRQueue Failure for Subject');
        
        Group csrQueue = [SELECT Id FROM Group WHERE DeveloperName = 'CSR_Queue' LIMIT 1];
        System.assertEquals(csrQueue.Id, createdTasks[0].OwnerId);
    }
    
    @IsTest
    static void testRI_ServiceRequestAssignmentHelper() {
        Test.startTest();
        RI_ServiceRequestAssignmentHelper.initializeAssignmentRules();
        RI_ServiceRequestAssignmentHelper result = RI_ServiceRequestAssignmentHelper.getAssignmentInfo('Cancellation', 'Insured Request');
        Test.stopTest();
        
        System.assertNotEquals(null, result);
        System.assertEquals('High', result.priority);
        System.assertEquals('AM', result.assignment);
        System.assertEquals(24, result.slaHours);
    }
    
    @IsTest
    static void testRI_ServiceRequestAssignmentHelperDefaultSubCategory() {
        Test.startTest();
        RI_ServiceRequestAssignmentHelper.initializeAssignmentRules();
        RI_ServiceRequestAssignmentHelper result = RI_ServiceRequestAssignmentHelper.getAssignmentInfo('Mortgagee Change', 'Any Subcategory');
        Test.stopTest();
        
        System.assertNotEquals(null, result);
        System.assertEquals('Medium', result.priority);
        System.assertEquals('CSR', result.assignment);
        System.assertEquals(24, result.slaHours);
    }
    
    @IsTest
    static void testRI_ServiceRequestAssignmentHelperNoMatch() {
        Test.startTest();
        RI_ServiceRequestAssignmentHelper.initializeAssignmentRules();
        RI_ServiceRequestAssignmentHelper result = RI_ServiceRequestAssignmentHelper.getAssignmentInfo('Non-Existent Type', 'Any Subcategory');
        Test.stopTest();
        
        System.assertEquals(null, result);
    }
}