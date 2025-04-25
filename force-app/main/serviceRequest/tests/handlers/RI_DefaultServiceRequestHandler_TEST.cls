@isTest
private class RI_DefaultServiceRequestHandler_TEST {

    private static Id profileId = [SELECT Id FROM Profile WHERE Name = 'RNG Producer' LIMIT 1].Id;

    @testSetup
    static void setupData() {
        insert new RI_Crypto_Key__c(Key__c = 'ahQG8T9cIqXGXUw6HmT88E7qu24kYKi4RCjEVqVBoik=');

        User producer = RI_TestUtility.createUser('Producer', 'User', profileId);
        producer.VRNA__Producer__c = true;
        producer.Phone = '7645689860';
        producer.Email = 'producer@example.com';
        insert producer;
        
        User am = RI_TestUtility.createUser('AM', 'User', profileId);
        am.VRNA__Account_Manager__c = true;
        am.Phone = '9864589081';
        am.Email = 'am@example.com';
        insert am;
        
        User csr = RI_TestUtility.createUser('CSR', 'User', profileId);
        csr.CSR__c = true;
        csr.Phone = '6544569807';
        csr.Email = 'csr@example.com';
        insert csr;
        
        Account accountCustomer = RI_TestUtility.createAccount('Customer Account');
        insert accountCustomer;
        
        VRNA__Policy__c policy = RI_TestUtility.createPolicy(accountCustomer.Id, null, false);
        policy.VRNA__Primary_Producer__c = producer.Id;
        policy.VRNA__Account_Manager__c = am.Id;
        policy.Customer_Service_Representative__c = csr.Id;
        insert policy;
    }

    @isTest
    static void testDefaultHandlerProcessesRequest() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        RI_ServiceRequestDto dto = new RI_ServiceRequestDto();
        dto.associatedId = policy.Id;
        dto.serviceType = 'General Inquiry';   // Unmapped type
        dto.serviceSubType = 'N/A';            // Unmapped subtype
        dto.additionalDetails = 'Need some help understanding the policy';

        RI_ServiceRequestHandler handler = RI_ServiceRequestHandlerFactory.createHandler(dto.serviceType, dto.serviceSubType);

        Test.startTest();
        String taskId = handler.processRequest(dto);
        Test.stopTest();

        Task createdTask = [SELECT Id, Type, WhatId, Subject FROM Task WHERE Id = :taskId];
        System.assertEquals(policy.Id, createdTask.WhatId, 'Task should be linked to the correct policy');
        System.assertTrue(createdTask.Subject.contains('General Inquiry'), 'Task subject should reference the subtype');
        System.assertEquals('Service Request - General Inquiry', createdTask.Type, 'Task type should reflect general inquiry');
    }
}