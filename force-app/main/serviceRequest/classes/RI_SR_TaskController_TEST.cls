@isTest
private class RI_SR_TaskController_TEST {
    
    @isTest
    static void testGetRemovedVehicleIdsSuccess() {
        Task task = new Task(
            Subject = 'Test Vehicle Removal',
            Removed_Vehicle_Ids__c = 'a1B123456789XYZ,a1B123456789ABC'
        );
        insert task;

        Test.startTest();
        String result = RI_SR_TaskController.getRemovedVehicleIds(task.Id);
        Test.stopTest();

        System.assertEquals('a1B123456789XYZ,a1B123456789ABC', result, 'Should return correct vehicle IDs');
    }

    @isTest
    static void testGetRemovedDriverIdsSuccess() {
        Task task = new Task(
            Subject = 'Test Driver Removal',
            Removed_Driver_Ids__c = 'a1C987654321XYZ,a1C987654321ABC'
        );
        insert task;

        Test.startTest();
        String result = RI_SR_TaskController.getRemovedDriverIds(task.Id);
        Test.stopTest();

        System.assertEquals('a1C987654321XYZ,a1C987654321ABC', result, 'Should return correct driver IDs');
    }

    
    @isTest
    static void testGetRemovedVehicleIdsNullId() {
        Test.startTest();
        try {
            RI_SR_TaskController.getRemovedVehicleIds(null);
        } catch (AuraHandledException ex) {
            System.assert(ex.getMessage().contains('exception'), 'Should throw exception');
        }
        Test.stopTest();
    }

    @isTest
    static void testGetRemovedDriverIdsNullId() {
        Test.startTest();
        try {
            RI_SR_TaskController.getRemovedDriverIds(null);
        } catch (AuraHandledException ex) {
            System.assert(ex.getMessage().contains('exception'), 'Should throw exception');
        }
        Test.stopTest();
    }

    @isTest
    static void testGetRemovedVehicleIdsInvalidId() {
        Test.startTest();
        try {
            // This ID doesn't exist
            RI_SR_TaskController.getRemovedVehicleIds('00T000000000000AAA');
            System.assert(false, 'Expected AuraHandledException was not thrown');
        } catch (AuraHandledException ex) {
            System.debug('getMessage' + ex.getMessage());
            System.assert(ex.getMessage().contains('exception'), 'Should handle query exception');
        }
        Test.stopTest();
    }

    @isTest
    static void testGetRemovedDriverIdsInvalidId() {
        Test.startTest();
        try {
            // This ID doesn't exist
            RI_SR_TaskController.getRemovedDriverIds('00T000000000000AAA');
            System.assert(false, 'Expected AuraHandledException was not thrown');
        } catch (AuraHandledException ex) {
            System.assert(ex.getMessage().contains('exception'), 'Should handle query exception');
        }
        Test.stopTest();
    }
}