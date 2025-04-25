@isTest
private class RI_AddDriverHandler_TEST {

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
    static void testProcessRequestCreatesTaskAndDrivers() {
        VRNA__Policy__c policy = [SELECT Id, Name FROM VRNA__Policy__c LIMIT 1];

        RI_ServiceRequestDto dto = new RI_ServiceRequestDto();
        dto.associatedId = policy.Id;
        dto.serviceType = 'Add / Remove Drivers';
        dto.serviceSubType = 'Add Driver';
        dto.additionalDetails = 'Add a new driver';

        RI_ServiceRequestDto.DriverWrapper driver = new RI_ServiceRequestDto.DriverWrapper();
        driver.firstName = 'John';
        driver.lastName = 'Doe';
        driver.dateOfBirth = Date.newInstance(1990, 5, 15);
        driver.licenceNumber = 'X1234567';
        driver.licencedDate = Date.newInstance(2010, 5, 15);

        dto.drivers = new List<RI_ServiceRequestDto.DriverWrapper> { driver };

        RI_ServiceRequestHandler handler = RI_ServiceRequestHandlerFactory.createHandler(dto.serviceType, dto.serviceSubType);

        Test.startTest();
        String taskId = handler.processRequest(dto);
        Test.stopTest();

        Task createdTask = [SELECT Id, Subject, Type, WhatId FROM Task WHERE Id = :taskId];
        System.assertEquals('Service Request - Add / Remove Drivers', createdTask.Type, 'Task type should be "Service Request - Add / Remove Drivers"');
        System.assertEquals(policy.Id, createdTask.WhatId, 'Task should be linked to the correct policy');

        List<SR_Driver__c> drivers = [
            SELECT Id, First_Name__c, Last_Name__c, Date_of_Birth__c, License_Number__c, Licensed_Date__c, Related_Task__c 
            FROM SR_Driver__c 
            WHERE Related_Task__c = :taskId
        ];

        System.assertEquals(1, drivers.size(), 'Exactly one driver record should be inserted');
        System.assertEquals('John', drivers[0].First_Name__c, 'Driver first name should be John');
        System.assertEquals('Doe', drivers[0].Last_Name__c, 'Driver last name should be Doe');
        System.assertEquals(Date.newInstance(1990, 5, 15), drivers[0].Date_of_Birth__c, 'Driver DOB should match');
        System.assertEquals('X1234567', drivers[0].License_Number__c, 'Driver license number should match');
        System.assertEquals(Date.newInstance(2010, 5, 15), drivers[0].Licensed_Date__c, 'Driver licensed date should match');
    }
}