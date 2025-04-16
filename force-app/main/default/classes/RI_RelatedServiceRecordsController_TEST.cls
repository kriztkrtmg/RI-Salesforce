@isTest
private class RI_RelatedServiceRecordsController_TEST {

    @isTest
    static void testGetRelatedDriversAndVehicles() {
        // Create a test Task
        Task task = new Task(
            Subject = 'Test Service Request',
            Status = 'Not Started',
            Priority = 'Normal'
        );
        insert task;

        // Create test Driver
        SR_Driver__c driver = new SR_Driver__c(
            Related_Task__c = task.Id,
            First_Name__c = 'Test',
            Last_Name__c = 'Driver',
            Date_of_Birth__c = Date.newInstance(1990, 1, 1),
            License_Number__c = 'D1234567',
            Licensed_Date__c = Date.newInstance(2010, 1, 1)
        );

        // Create test Vehicle
        SR_Vehicle__c vehicle = new SR_Vehicle__c(
            Related_Task__c = task.Id,
            VIN__c = '1HGCM82633A123456',
            Year__c = '2020',
            Make__c = 'Toyota',
            Model__c = 'Camry'
        );

        insert new List<SObject>{ driver, vehicle };

        Test.startTest();
        Map<String, List<sObject>> result = RI_RelatedServiceRecordsController.getRelatedDriversAndVehicles(task.Id);
        Test.stopTest();

        System.assert(result.containsKey('drivers'), 'Drivers key should be present in result map');
        System.assert(result.containsKey('vehicles'), 'Vehicles key should be present in result map');

        List<sObject> fetchedDrivers = result.get('drivers');
        List<sObject> fetchedVehicles = result.get('vehicles');

        System.assertEquals(1, fetchedDrivers.size(), 'There should be 1 driver returned');
        System.assertEquals(1, fetchedVehicles.size(), 'There should be 1 vehicle returned');

        SR_Driver__c fetchedDriver = (SR_Driver__c)fetchedDrivers[0];
        System.assertEquals('Test', fetchedDriver.First_Name__c, 'Driver first name mismatch');

        SR_Vehicle__c fetchedVehicle = (SR_Vehicle__c)fetchedVehicles[0];
        System.assertEquals('Toyota', fetchedVehicle.Make__c, 'Vehicle make mismatch');
    }

}