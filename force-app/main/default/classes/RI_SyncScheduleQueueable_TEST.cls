@IsTest
private class RI_SyncScheduleQueueable_TEST {
    
    private static final Map<String, RecordTypeInfo> POLICY_RT_DEVNAME_TO_RTI = Schema.SObjectType.VRNA__Policy__c.getRecordTypeInfosByDeveloperName();

    @IsTest
    static void testSyncSchedule() {
        // Create test data
        Account account = RI_TestUtility.createAccount('Test Account');
        insert account;
        
        Driver__c driver = RI_TestUtility.createDriver(account.Id);
        insert driver;

        Vehicle__c vehicle = RI_TestUtility.createVehicle(account.Id);
        insert vehicle;

        Property__c property = RI_TestUtility.createProperty(account.Id);
        insert property;
        
        VRNA__Policy__c  policy = RI_TestUtility.createPolicy(account.Id, null, false);
        insert policy;

        // Create test instance of the queueable class
        RI_SyncScheduleQueueable syncSchedule1 = new RI_SyncScheduleQueueable(policy.Id, RI_SyncScheduleQueueable.ASSETS_TYPE_DRIVER, new List<SObject>{driver});
        RI_SyncScheduleQueueable syncSchedule2 = new RI_SyncScheduleQueueable(policy.Id, RI_SyncScheduleQueueable.ASSETS_TYPE_VEHICLE, new List<SObject>{vehicle});
        RI_SyncScheduleQueueable syncSchedule3 = new RI_SyncScheduleQueueable(policy.Id, RI_SyncScheduleQueueable.ASSETS_TYPE_PROPERTY, new List<SObject>{property});

        // Enqueue the queueable for execution
        Test.startTest();
        System.enqueueJob(syncSchedule1);
        System.enqueueJob(syncSchedule2);
        System.enqueueJob(syncSchedule3);
        Test.stopTest();

        // Assert the results or query the database to verify the changes
        List<VRNA__PL_Schedule__c> createdDriverSchedules = [SELECT Id, Name FROM VRNA__PL_Schedule__c WHERE PL_Driver_Assets__c = :driver.Id];
        System.assertEquals(1, createdDriverSchedules.size(), 'Driver__c should be created in VRNA__PL_Schedule__c');
        
        List<VRNA__PL_Schedule__c> createdPropertySchedules = [SELECT Id, Name FROM VRNA__PL_Schedule__c WHERE PL_Property_Assets__c = :property.Id];
        System.assertEquals(1, createdPropertySchedules.size(), 'Property__c should be created in VRNA__PL_Schedule__c');
       	
        List<VRNA__PL_Vehicle__c> createdPLVehicle = [SELECT Id, Name FROM VRNA__PL_Vehicle__c WHERE PL_Vehicle_Assets__c = :vehicle.Id];
        System.assertEquals(1, createdPLVehicle.size(), 'Vehicle__c should be created in VRNA__PL_Vehicle__c');
         
    }
    
    @IsTest
    static void testSyncScheduleUpdate() {
        
        // Create an test data
        Account account = RI_TestUtility.createAccount('Test Account');
        insert account;
        
        Driver__c driver = RI_TestUtility.createDriver(account.Id);
        insert driver;

        Vehicle__c vehicle = RI_TestUtility.createVehicle(account.Id);
        insert vehicle;

        Property__c property = RI_TestUtility.createProperty(account.Id);
        insert property;
        
        VRNA__Policy__c  policy = RI_TestUtility.createPolicy(account.Id, null, false);
        insert policy;
        
        VRNA__PL_Schedule__c  plDriver = RI_TestUtility.createPLDriverSchedule(policy.Id, driver.Id);
        insert plDriver;
        
        VRNA__PL_Vehicle__c  plVehicle = RI_TestUtility.createPLVehicleSchedule(policy.Id, vehicle.Id);
        insert plVehicle;
        
        VRNA__PL_Schedule__c  plLocation = RI_TestUtility.createPLLocationSchedule(policy.Id, property.Id);
        insert plLocation;
        
        driver.First_Name__c = 'DriverFirstName';
        update driver;
        vehicle.Make__c = 'SUZUKI';
        update vehicle;
        property.Property_State__c = 'NY';
        update property;

        // Create test instance of the queueable class
        RI_SyncScheduleQueueable syncSchedule1 = new RI_SyncScheduleQueueable(policy.Id, RI_SyncScheduleQueueable.ASSETS_TYPE_DRIVER, new List<SObject>{driver});
        RI_SyncScheduleQueueable syncSchedule2 = new RI_SyncScheduleQueueable(policy.Id, RI_SyncScheduleQueueable.ASSETS_TYPE_VEHICLE, new List<SObject>{vehicle});
        RI_SyncScheduleQueueable syncSchedule3 = new RI_SyncScheduleQueueable(policy.Id, RI_SyncScheduleQueueable.ASSETS_TYPE_PROPERTY, new List<SObject>{property});

        // Enqueue the queueable for execution
        Test.startTest();
        System.enqueueJob(syncSchedule1);
        System.enqueueJob(syncSchedule2);
        System.enqueueJob(syncSchedule3);
        Test.stopTest();

        // Assert the results or query the database to verify the changes
        List<VRNA__PL_Schedule__c> updatedDriverSchedules = [SELECT Id, VRNA__Driver_GivenName__c FROM VRNA__PL_Schedule__c WHERE PL_Driver_Assets__c = :driver.Id];
        System.assertEquals('DriverFirstName', updatedDriverSchedules[0].VRNA__Driver_GivenName__c, 'Driver should be updated in VRNA__PL_Schedule__c');
        
        List<VRNA__PL_Schedule__c> updatedPropertySchedules = [SELECT Id, VRNA__Location_PhysicalAddress_StateOrProvince__c FROM VRNA__PL_Schedule__c WHERE PL_Property_Assets__c = :property.Id];
        System.assertEquals('NY', updatedPropertySchedules[0].VRNA__Location_PhysicalAddress_StateOrProvince__c, 'Property should be updated in VRNA__PL_Schedule__c');
       	
        List<VRNA__PL_Vehicle__c> updatedPLVehicle = [SELECT Id, VRNA__Vehicle_ManufacturersName__c FROM VRNA__PL_Vehicle__c WHERE PL_Vehicle_Assets__c = :vehicle.Id];
        System.assertEquals('SUZUKI', updatedPLVehicle[0].VRNA__Vehicle_ManufacturersName__c, 'Property should be updated in VRNA__PL_Schedule__c');
        
    }
    
    @IsTest
    static void testSyncScheduleException() {
        // Create an test data
        Account account = RI_TestUtility.createAccount('Test Account');
        insert account;
        
        VRNA__Policy__c  policy = RI_TestUtility.createPolicy(account.Id, null, false);
        insert policy;
        
        // Create test instance of the queueable class
        RI_SyncScheduleQueueable syncSchedule = new RI_SyncScheduleQueueable(policy.Id, RI_SyncScheduleQueueable.ASSETS_TYPE_DRIVER, null);

        // Enqueue the queueable for execution
        Test.startTest();
        System.enqueueJob(syncSchedule);
        Test.stopTest();

        // Assert the results or query the database to verify the changes
        List<VRNA__PL_Schedule__c> updatedDriverSchedules = [SELECT Id FROM VRNA__PL_Schedule__c];
        System.assertEquals(0, updatedDriverSchedules.size(), 'Driver should not be created in VRNA__PL_Schedule__c');
        
    }
}