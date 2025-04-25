@isTest
private class RI_RemoveVehicleHandler_TEST {

    private static Id profileId = [SELECT Id FROM Profile WHERE Name = 'RNG Producer' LIMIT 1].Id;

    @testSetup
    static void setupData() {
        // Insert crypto setting
        insert new RI_Crypto_Key__c(Key__c = 'ahQG8T9cIqXGXUw6HmT88E7qu24kYKi4RCjEVqVBoik=');

        // Create Users
        User producer = RI_TestUtility.createUser('Producer', 'User', profileId);
        producer.VRNA__Producer__c = true;
        producer.Phone = '7645689860';
        producer.Email = 'producer@example.com';
        producer.Id = null;
        insert producer;
        
        User am = RI_TestUtility.createUser('AM', 'User', profileId);
        am.VRNA__Account_Manager__c = true;
        am.Phone = '9864589081';
        am.Email = 'am@example.com';
        am.Id = null;
        insert am;
        
        User csr = RI_TestUtility.createUser('CSR', 'User', profileId);
        csr.CSR__c = true;
        csr.Phone = '6544569807';
        csr.Email = 'csr@example.com';
        csr.Id = null;
        insert csr;
        
        Account accountCustomer = RI_TestUtility.createAccount('Customer Account');
		insert accountCustomer;
        
        // Create Policy
        VRNA__Policy__c policy = RI_TestUtility.createPolicy(accountCustomer.Id, null, false);
        policy.VRNA__Primary_Producer__c = producer.Id;
		policy.VRNA__Account_Manager__c = am.Id;
        policy.Customer_Service_Representative__c = csr.Id;
		insert policy;
    }

    @isTest
    static void testProcessRequestPopulatesRemovedVehicleIds() {
        VRNA__Policy__c policy = [SELECT Id, Name FROM VRNA__Policy__c LIMIT 1];

        // Prepare DTO
        RI_ServiceRequestDto dto = new RI_ServiceRequestDto();
        dto.associatedId = policy.Id;
        dto.serviceType = 'Add / Remove Vehicles';
        dto.serviceSubType = 'Remove Vehicle';
        dto.additionalDetails = 'Please remove the following vehicle(s)';
        dto.vehicleIdsToRemove = new List<String>{ 'VEH001', 'VEH002' };

        RI_ServiceRequestHandler handler = RI_ServiceRequestHandlerFactory.createHandler(dto.serviceType, dto.serviceSubType);

        Test.startTest();
        String taskId = handler.processRequest(dto);
        Test.stopTest();

        Task createdTask = [SELECT Id, Type, WhatId, Removed_Vehicle_Ids__c FROM Task WHERE Id = :taskId];
        System.assertEquals('Service Request - Add / Remove Vehicles', createdTask.Type, 'Task Type should be "Add / Remove Vehicles"');
        System.assertEquals(policy.Id, createdTask.WhatId, 'Task should be linked to the correct policy');
        System.assertEquals('VEH001,VEH002', createdTask.Removed_Vehicle_Ids__c, 'Vehicle IDs should be joined correctly');
    }
}