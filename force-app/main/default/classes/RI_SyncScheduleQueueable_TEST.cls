@IsTest
private class RI_SyncScheduleQueueable_TEST {
    
    private static final Map<String, RecordTypeInfo> POLICY_RT_DEVNAME_TO_RTI = Schema.SObjectType.VRNA__Policy__c.getRecordTypeInfosByDeveloperName();

    @IsTest
    static void testSyncSchedule() {
        // Create test data
        
        // Create an Account record
        Account account = new Account();
        account.Name = 'Test Account';
        insert account;
        
        Driver__c driver = new Driver__c();
        driver.Name = 'Test Driver';
        driver.Account__c = account.Id;
        driver.First_Name__c = 'Driver';
        insert driver;

        Vehicle__c vehicle = new Vehicle__c();
        vehicle.Account__c = account.Id;
        vehicle.Multi_car_Discount__c = true;
        insert vehicle;

        Property__c property = new Property__c();
        property.Account__c = account.Id;
        insert property;
        
        // Create a Policy record
        VRNA__Policy__c  policy = new VRNA__Policy__c ();
        policy.Name = 'Test Policy';
        policy.VRNA__Account__c = account.Id;
        policy.VRNA__Policy_Type__c = 'Homeowners';
        policy.RecordTypeId = POLICY_RT_DEVNAME_TO_RTI.get('Prospective_PL').getRecordTypeId();
        insert policy;

        // Create a policyId and assetSObject for testing
        Id policyId = policy.Id;
        Map<String, SObject> assetSObject = new Map<String, SObject>();
        assetSObject.put(RI_AssetType.DRIVER, driver);
        assetSObject.put(RI_AssetType.VEHICLE, vehicle);
        assetSObject.put(RI_AssetType.PROPERTY, property);

        // Create test instance of the queueable class
        RI_SyncScheduleQueueable syncSchedule = new RI_SyncScheduleQueueable(policyId, assetSObject);

        // Enqueue the queueable for execution
        Test.startTest();
        System.enqueueJob(syncSchedule);
        Test.stopTest();

        // Assert the results or query the database to verify the changes
        List<VRNA__PL_Schedule__c> createdSchedules = [SELECT Id, Name, PL_Driver_Assets__c, PL_Property_Assets__c FROM VRNA__PL_Schedule__c];
        System.assertEquals(driver.Id, createdSchedules[0].PL_Driver_Assets__c, 'Driver was not mapped correctly');
       	System.assertEquals(property.Id, createdSchedules[1].PL_Property_Assets__c, 'Property was not mapped correctly');

        List<VRNA__PL_Vehicle__c> createdVehicles = [SELECT Id, Name, PL_Vehicle_Assets__c FROM VRNA__PL_Vehicle__c];
        System.assertEquals(vehicle.Id, createdVehicles[0].PL_Vehicle_Assets__c, 'Vehicle was not mapped correctly');
        
        // Create test instance of the queueable class
        driver.Last_Name__c = 'Driver Last Name';
        vehicle.Actual_Year_Built__c = '2000';
        property.Animal_Exposure__c = true;
        
        //Test for update schedule
        Map<String, SObject> assetSObject1 = new Map<String, SObject>();
        assetSObject1.put(RI_AssetType.DRIVER, driver);
        assetSObject1.put(RI_AssetType.VEHICLE, vehicle);
        assetSObject1.put(RI_AssetType.PROPERTY, property);
        
        RI_SyncScheduleQueueable syncSchedule1 = new RI_SyncScheduleQueueable(policyId, assetSObject1);
        
        // Enqueue the queueable for execution
        System.enqueueJob(syncSchedule1);
        
        // Assert the results or query the database to verify the changes
        List<VRNA__PL_Schedule__c> updatedSchedules = [SELECT Id, Name, PL_Driver_Assets__c, PL_Property_Assets__c FROM VRNA__PL_Schedule__c];
        System.assertEquals(driver.Id, updatedSchedules[0].PL_Driver_Assets__c, 'Driver was not mapped correctly');
       	System.assertEquals(property.Id, updatedSchedules[1].PL_Property_Assets__c, 'Property was not mapped correctly');

        List<VRNA__PL_Vehicle__c> updatedVehicles = [SELECT Id, Name, PL_Vehicle_Assets__c FROM VRNA__PL_Vehicle__c];
        System.assertEquals(vehicle.Id, updatedVehicles[0].PL_Vehicle_Assets__c, 'Vehicle was not mapped correctly');
         
    }
}
