@isTest
private class RI_AddVehicleHandler_TEST {
    
    private static Id profileId = [SELECT Id FROM Profile WHERE Name = 'RNG Producer' LIMIT 1].Id;

    @testSetup
    static void setupData() {
        insert new RI_Crypto_Key__c(Key__c = 'ahQG8T9cIqXGXUw6HmT88E7qu24kYKi4RCjEVqVBoik=');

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

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(accountCustomer.Id, null, false);
        policy.VRNA__Primary_Producer__c = producer.Id;
        policy.VRNA__Account_Manager__c = am.Id;
        policy.Customer_Service_Representative__c = csr.Id;
        insert policy;
    }

    @isTest
    static void testProcessRequestCreatesTaskAndVehicles() {
        VRNA__Policy__c policy = [SELECT Id, Name FROM VRNA__Policy__c LIMIT 1];

        RI_ServiceRequestDto dto = new RI_ServiceRequestDto();
        dto.associatedId = policy.Id;
        dto.serviceType = 'Add / Remove Vehicles';
        dto.serviceSubType = 'Add Vehicle';
        dto.additionalDetails = 'Please add a new car';

        RI_ServiceRequestDto.VehicleWrapper vehicle = new RI_ServiceRequestDto.VehicleWrapper();
        vehicle.vin = '1HGCM82633A123456';
        vehicle.year = '2023';
        vehicle.make = 'Toyota';
        vehicle.model = 'Camry';

        dto.vehicles = new List<RI_ServiceRequestDto.VehicleWrapper> { vehicle };

        RI_ServiceRequestHandler handler = RI_ServiceRequestHandlerFactory.createHandler(dto.serviceType, dto.serviceSubType);

        Test.startTest();
        String taskId = handler.processRequest(dto);
        Test.stopTest();

        Task createdTask = [SELECT Id, Subject, Type, WhatId FROM Task WHERE Id = :taskId];
        System.assertEquals('Service Request - Add / Remove Vehicles', createdTask.Type, 'Task type should be "Service Request - Add / Remove Vehicles"');
        System.assertEquals(policy.Id, createdTask.WhatId, 'Task should be linked to the correct policy');

        List<SR_Vehicle__c> vehicles = [
            SELECT Id, VIN__c, Year__c, Make__c, Model__c, Related_Task__c 
            FROM SR_Vehicle__c 
            WHERE Related_Task__c = :taskId
        ];

        System.assertEquals(1, vehicles.size(), 'Exactly one vehicle record should be inserted');
        System.assertEquals('Toyota', vehicles[0].Make__c, 'Vehicle make should be Toyota');
        System.assertEquals('Camry', vehicles[0].Model__c, 'Vehicle model should be Camry');
        System.assertEquals('1HGCM82633A123456', vehicles[0].VIN__c, 'Vehicle VIN should match');
        System.assertEquals('2023', vehicles[0].Year__c, 'Vehicle year should be 2023');
    }
}