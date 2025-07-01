@isTest
private class RI_ServiceRequestHandlers_TEST {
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
    static void testProcessRequestCreatesTaskForCancellation() {
        VRNA__Policy__c policy = [SELECT Id, Name FROM VRNA__Policy__c LIMIT 1];

        RI_ServiceRequestDto dto = new RI_ServiceRequestDto();
        dto.associatedId = policy.Id;
        dto.serviceType = 'Cancellation';
        dto.serviceSubType = 'Insured Request';
        dto.additionalDetails = 'Please cancel my policy';
        dto.cancellationDate = Date.newInstance(2025, 4, 25);
        dto.cancellationReason = 'Unhappy';

        RI_ServiceRequestHandler handler = RI_ServiceRequestHandlerFactory.createHandler(
            dto.serviceType,
            dto.serviceSubType
        );

        Test.startTest();
        String taskId = handler.processRequest(dto);
        Test.stopTest();

        Task createdTask = [SELECT Id, Subject, Type, OwnerId, Policy__c FROM Task WHERE Id = :taskId];
        System.assertEquals(
            'SR - Cancellation/Insured Request : ' + policy.Name,
            createdTask.Subject,
            'Subject Mismatch'
        );
        System.assertEquals('Service Request - Cancellation', createdTask.Type, 'Type Mismatch');
        System.assertEquals(policy.Id, createdTask.Policy__c, 'Policy Mismatch');
        System.assertNotEquals(null, createdTask.OwnerId, 'Owner Id cannot be null');
    }

    @isTest
    static void testDefaultHandlerProcessesRequest() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        RI_ServiceRequestDto dto = new RI_ServiceRequestDto();
        dto.associatedId = policy.Id;
        dto.serviceType = 'Policy Related Query';
        dto.serviceSubType = 'N/A';
        dto.additionalDetails = 'Need some help understanding the policy';

        RI_ServiceRequestHandler handler = RI_ServiceRequestHandlerFactory.createHandler(
            dto.serviceType,
            dto.serviceSubType
        );

        Test.startTest();
        String taskId = handler.processRequest(dto);
        Test.stopTest();

        Task createdTask = [SELECT Id, Type, WhatId, Subject FROM Task WHERE Id = :taskId];
        System.assertEquals(policy.Id, createdTask.WhatId, 'Policy Mismatch');
        System.assert(createdTask.Subject.contains('Policy Related Query'), 'Subject Mismatch');
        System.assertEquals('Service Request - Policy Related Query', createdTask.Type, 'Type Mismatch');
    }

    @isTest
    static void testProcessRequestPopulatesRemovedDriverIds() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        RI_ServiceRequestDto dto = new RI_ServiceRequestDto();
        dto.associatedId = policy.Id;
        dto.serviceType = 'Add / Remove Drivers';
        dto.serviceSubType = 'Remove Driver';
        dto.additionalDetails = 'Please remove the following driver';
        dto.driverIdsToRemove = new List<String>{ 'DRV123', 'DRV456' };

        RI_ServiceRequestHandler handler = RI_ServiceRequestHandlerFactory.createHandler(
            dto.serviceType,
            dto.serviceSubType
        );

        Test.startTest();
        String taskId = handler.processRequest(dto);
        Test.stopTest();

        Task createdTask = [SELECT Removed_Driver_Ids__c FROM Task WHERE Id = :taskId];
        System.assertEquals('DRV123,DRV456', createdTask.Removed_Driver_Ids__c, 'Removed Driver Ids should match');
    }

    @isTest
    static void testProcessRequestPopulatesRemovedVehicleIds() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        RI_ServiceRequestDto dto = new RI_ServiceRequestDto();
        dto.associatedId = policy.Id;
        dto.serviceType = 'Add / Remove Vehicles';
        dto.serviceSubType = 'Remove Vehicle';
        dto.additionalDetails = 'Please remove the following vehicle(s)';
        dto.vehicleIdsToRemove = new List<String>{ 'VEH001', 'VEH002' };

        RI_ServiceRequestHandler handler = RI_ServiceRequestHandlerFactory.createHandler(
            dto.serviceType,
            dto.serviceSubType
        );

        Test.startTest();
        String taskId = handler.processRequest(dto);
        Test.stopTest();

        Task createdTask = [SELECT Removed_Vehicle_Ids__c FROM Task WHERE Id = :taskId];
        System.assertEquals('VEH001,VEH002', createdTask.Removed_Vehicle_Ids__c, 'Removed Vehicle Ids should match');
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

        dto.drivers = new List<RI_ServiceRequestDto.DriverWrapper>{ driver };

        RI_ServiceRequestHandler handler = RI_ServiceRequestHandlerFactory.createHandler(
            dto.serviceType,
            dto.serviceSubType
        );

        Test.startTest();
        String taskId = handler.processRequest(dto);
        Test.stopTest();

        Task createdTask = [SELECT Id, Subject, Type, WhatId FROM Task WHERE Id = :taskId];
        System.assertEquals(
            'Service Request - Add / Remove Drivers',
            createdTask.Type,
            'Task type should be "Service Request - Add / Remove Drivers"'
        );
        System.assertEquals(policy.Id, createdTask.WhatId, 'Task should be linked to the correct policy');

        List<SR_Driver__c> drivers = [
            SELECT
                Id,
                First_Name__c,
                Last_Name__c,
                Date_of_Birth__c,
                License_Number__c,
                Licensed_Date__c,
                Related_Task__c
            FROM SR_Driver__c
            WHERE Related_Task__c = :taskId
        ];

        System.assertEquals(1, drivers.size(), 'Exactly one driver record should be inserted');
        System.assertEquals('John', drivers[0].First_Name__c, 'Driver first name should be John');
        System.assertEquals('Doe', drivers[0].Last_Name__c, 'Driver last name should be Doe');
        System.assertEquals(Date.newInstance(1990, 5, 15), drivers[0].Date_of_Birth__c, 'Driver DOB should match');
        System.assertEquals('X1234567', drivers[0].License_Number__c, 'Driver license number should match');
        System.assertEquals(
            Date.newInstance(2010, 5, 15),
            drivers[0].Licensed_Date__c,
            'Driver licensed date should match'
        );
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

        dto.vehicles = new List<RI_ServiceRequestDto.VehicleWrapper>{ vehicle };

        RI_ServiceRequestHandler handler = RI_ServiceRequestHandlerFactory.createHandler(
            dto.serviceType,
            dto.serviceSubType
        );

        Test.startTest();
        String taskId = handler.processRequest(dto);
        Test.stopTest();

        Task createdTask = [SELECT Id, Subject, Type, WhatId FROM Task WHERE Id = :taskId];
        System.assertEquals(
            'Service Request - Add / Remove Vehicles',
            createdTask.Type,
            'Task type should be "Service Request - Add / Remove Vehicles"'
        );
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

    @isTest
    static void testProcessRequestCreatesTaskForRenewalReview() {
        VRNA__Policy__c policy = [SELECT Id, Name FROM VRNA__Policy__c LIMIT 1];

        RI_ServiceRequestDto dto = new RI_ServiceRequestDto();
        dto.associatedId = policy.Id;
        dto.serviceType = 'Renewals Related';
        dto.serviceSubType = 'Renewal Review';
        dto.additionalDetails = 'Please proceed for the reviewing my Policy Renewal';
        dto.preferredContactDate = Date.newInstance(2025, 5, 15);

        RI_ServiceRequestHandler handler = RI_ServiceRequestHandlerFactory.createHandler(
            dto.serviceType,
            dto.serviceSubType
        );

        Test.startTest();
        String taskId = handler.processRequest(dto);
        Test.stopTest();

        Task createdTask = [SELECT Id, Subject, Type, OwnerId, Policy__c FROM Task WHERE Id = :taskId];
        System.assertEquals(
            'SR - Renewals Related/Renewal Review : ' + policy.Name,
            createdTask.Subject,
            'Subject Mismatch'
        );
        System.assertEquals('Service Request - Renewals Related', createdTask.Type, 'Type Mismatch');
        System.assertEquals(policy.Id, createdTask.Policy__c, 'Policy Mismatch');
        System.assertNotEquals(null, createdTask.OwnerId, 'Owner Id cannot be null');
    }

    @isTest
    static void testQuoteAcceptedHandler() {
        // Use @testSetup data
        VRNA__Policy__c policy = [SELECT Id, Name FROM VRNA__Policy__c LIMIT 1];

        // Create carrier account using utility method
        Account carrierAccount = RI_TestUtility.createCarrierAccount('Safeco Ins Co Of Illinois');
        insert carrierAccount;

        // Create proposed carrier with 'Won' status
        Proposed_Carrier__c proposedCarrier = RI_TestUtility.createProposedCarrier(carrierAccount.Id, policy.Id);
        proposedCarrier.Status__c = 'Won';
        proposedCarrier.Comments__c = 'it is recommended to the insured';
        proposedCarrier.Policy_Term__c = '2';
        proposedCarrier.Premium__c = 2000;
        insert proposedCarrier;

        // Create service request DTO
        RI_ServiceRequestDto dto = new RI_ServiceRequestDto();
        dto.associatedId = policy.Id;
        dto.serviceType = 'Quote Accepted';
        dto.serviceSubType = 'N/A';
        dto.secondaryAssociatedId = proposedCarrier.Id;

        // Create handler using factory
        RI_ServiceRequestHandler handler = RI_ServiceRequestHandlerFactory.createHandler(
            dto.serviceType,
            dto.serviceSubType
        );

        Test.startTest();
        String taskId = handler.processRequest(dto);
        Test.stopTest();

        // Verify results
        Task createdTask = [
            SELECT
                Id,
                Subject,
                Type,
                Service_Request_Type__c,
                Proposed_Carrier__c,
                Additional_Details__c,
                WhatId,
                Policy__c
            FROM Task
            WHERE Id = :taskId
        ];

        System.assertEquals('SR - Quote Accepted : ' + policy.Name, createdTask.Subject, 'Subject Mismatch');
        System.assertEquals('Service Request - Quote Accepted', createdTask.Type, 'Type Mismatch');
        System.assertEquals('Quote Accepted', createdTask.Service_Request_Type__c, 'Service Request Type Mismatch');
        System.assertEquals(proposedCarrier.Id, createdTask.Proposed_Carrier__c, 'Proposed Carrier Mismatch');
        System.assertEquals(policy.Id, createdTask.WhatId, 'Policy Mismatch');
        System.assertEquals(policy.Id, createdTask.Policy__c, 'Policy Field Mismatch');
        System.assertEquals(
            'Quote Accepted - Safeco Ins Co Of Illinois\n\nAdditional comments: it is recommended to the insured',
            createdTask.Additional_Details__c,
            'Additional Details Mismatch'
        );
    }
}
