@isTest
private class RI_ServiceRequestAPI_TEST {
    private static final String ADDITIONAL_DETAILS = 'Test details for service request';
    
    @TestSetup
    static void setup(){
        // Create mock data for policy and users
        Profile p = [SELECT Id FROM Profile WHERE Name = 'RNG Producer' LIMIT 1];
        
        // Create AM User
        User amUser = RI_TestUtility.createUser('Account', 'Manager', p.Id);
		amUser.Email = 'am@example.com';
		amUser.VRNA__Account_Manager__c = true;
		amUser.Id = null;
		insert amUser;
        
        // Create CSR User
        User csrUser = RI_TestUtility.createUser('Customer', 'ServiceRep', p.Id);
        csrUser.Email = 'csr@example.com';
        csrUser.CSR__c = true;
        csrUser.Id = null;
        insert csrUser;
        
        // Create Producer User
        User producerUser = RI_TestUtility.createUser('Producer', 'User', p.Id);
        producerUser.Email = 'producer@example.com';
        producerUser.VRNA__Producer__c = true;
        producerUser.Id = null;
        insert producerUser;
        
        System.runAs(new User(Id = UserInfo.getUserId())) {
            // Create account and policy
            Account acc = RI_TestUtility.createAccount('Test Account');
            acc.VRNA__First_Name__c = 'John';
            acc.VRNA__Last_Name__c = 'Doe';
            insert acc;
    
            VRNA__Policy__c policy = RI_TestUtility.createPolicy(acc.Id, null, false);
            policy.VRNA__Account_Manager__c = amUser.Id;
            policy.Customer_Service_Representative__c = csrUser.Id;
            policy.VRNA__Primary_Producer__c = producerUser.Id;
            insert policy;
        }
    }

    @isTest
    static void testCreateServiceRequestAPISuccess() {
        // Get the test policy
        VRNA__Policy__c policy = [SELECT Id, Name FROM VRNA__Policy__c LIMIT 1];
        
        // Set up a service type that will map to existing assignment rules
        String serviceType = 'Billing Inquiry';
        String serviceSubType = null;
        
        // Create test request
        RI_ServiceRequestDto requestDto = new RI_ServiceRequestDto();
        requestDto.serviceType = serviceType;
        requestDto.serviceSubType = serviceSubType;
        requestDto.additionalDetails = ADDITIONAL_DETAILS;
        requestDto.associatedId = policy.Id;
        
        String requestBody = JSON.serialize(requestDto);
        
        // Set up the REST context
        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        req.requestURI = '/services/apexrest/createServiceRequestAPI';
        req.httpMethod = 'POST';
        req.requestBody = Blob.valueOf(requestBody);
        RestContext.request = req;
        RestContext.response = res;
        
        Test.startTest();
        // Call the API method
        RI_ServiceRequestAPI.doPost();
        Test.stopTest();

        // Verify the response
        String responseBody = res.responseBody.toString();
        RI_ServiceRequestResponseDto responseDto = (RI_ServiceRequestResponseDto)JSON.deserialize(responseBody, RI_ServiceRequestResponseDto.class);
        
        System.assertEquals(true, responseDto.success, 'Expected successful response');
        System.assertNotEquals(null, responseDto.id, 'Expected Task ID to be returned');
        System.assertEquals(null, responseDto.error, 'Expected no error message');
        
        // Verify the Task was created correctly
        Task createdTask = [SELECT Id, Subject, Type, Service_Request_Type__c, Sub_Type__c, Description, 
                            WhatId, Priority, ActivityDate, OwnerId FROM Task WHERE Id = :responseDto.id];
        
        // Get the CSR user ID since Billing Inquiry should be assigned to CSR
        User csrUser = [SELECT Id FROM User WHERE FirstName = 'Customer' AND LastName = 'ServiceRep' LIMIT 1];
        
        System.assertEquals('SR - ' + serviceType + '/' + serviceSubType + ' : ' + policy.Name, createdTask.Subject);
        System.assertEquals('Service Request - ' + serviceType, createdTask.Type);
        System.assertEquals(serviceType, createdTask.Service_Request_Type__c);
        System.assertEquals('High', createdTask.Priority); // According to the rules for 'Billing Inquiry'
        System.assertEquals(csrUser.Id, createdTask.OwnerId); // Should be assigned to CSR
    }
    
    @isTest
    static void testCreateServiceRequestAPIWithAMAssignment() {
        // Get the test policy
        VRNA__Policy__c policy = [SELECT Id, Name FROM VRNA__Policy__c LIMIT 1];
        
        // Set up a service type that will map to AM in the assignment rules
        String serviceType = 'Renewal Query';
        String serviceSubType = null;
        
        // Create test request
        RI_ServiceRequestDto requestDto = new RI_ServiceRequestDto();
        requestDto.serviceType = serviceType;
        requestDto.serviceSubType = serviceSubType;
        requestDto.additionalDetails = ADDITIONAL_DETAILS;
        requestDto.associatedId = policy.Id;
        
        Test.startTest();
        // Call the service request creation method directly
        String taskId = RI_ServiceRequestAPI.createServiceRequest(requestDto);
        Test.stopTest();
        
        // Verify the task was created
        System.assertNotEquals(null, taskId, 'Expected Task ID to be returned');
        
        // Get the AM user ID
        User amUser = [SELECT Id FROM User WHERE FirstName = 'Account' AND LastName = 'Manager' LIMIT 1];
        
        // Verify the task details
        Task createdTask = [SELECT Id, Subject, Priority, ActivityDate, OwnerId FROM Task WHERE Id = :taskId];
        
        System.assertEquals('Medium', createdTask.Priority); // According to the rules for 'Renewal Query'
        System.assertEquals(amUser.Id, createdTask.OwnerId); // Should be assigned to AM
    }
    

    @isTest
    static void testCreateServiceRequestWithSubType() {
        // Get the test policy
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];
        
        // Set up a service type with subtype
        String serviceType = 'Cancellation';
        String serviceSubType = 'Non-Pay';
        
        // Create test request
        RI_ServiceRequestDto requestDto = new RI_ServiceRequestDto();
        requestDto.serviceType = serviceType;
        requestDto.serviceSubType = serviceSubType;
        requestDto.additionalDetails = ADDITIONAL_DETAILS;
        requestDto.associatedId = policy.Id;
        
        Test.startTest();
        String taskId = RI_ServiceRequestAPI.createServiceRequest(requestDto);
        Test.stopTest();
        
        // Get CSR user
        User csrUser = [SELECT Id FROM User WHERE FirstName = 'Customer' AND LastName = 'ServiceRep' LIMIT 1];
        
        // Verify task details match the specific subtype rule
        Task createdTask = [SELECT Id, Priority, ActivityDate, OwnerId FROM Task WHERE Id = :taskId];
        System.assertEquals('High', createdTask.Priority);
        System.assertEquals(csrUser.Id, createdTask.OwnerId);
    }
}