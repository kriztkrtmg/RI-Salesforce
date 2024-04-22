@isTest
private class RI_CarrierLibrary_DeleteBatch_TEST {

    @isTest
    static void execute() {
        // Create admin user
        User adminUser = RI_TestUtility.createAdminUser();

        // Run the test as the admin user
        System.runAs(adminUser) {
            // Create test data
            List<Carrier_Library__c> carrierLibraries = new List<Carrier_Library__c>();
            for (Integer i = 0; i < 5; i++) {
                carrierLibraries.add(RI_TestUtility.createCarrierLibrary());
            }
            insert carrierLibraries;

            // Retrieve carrier library IDs for deletion
            List<Id> carrierLibrariesToDelete = new List<Id>();
            for (Carrier_Library__c carrierLibrary : carrierLibraries) {
                carrierLibrariesToDelete.add(carrierLibrary.Id);
            }

            // Test the batch execution
            Test.startTest();
            Database.executeBatch(new RI_CarrierLibrary_DeleteBatch());
            Test.stopTest();
                
            // Verify that carrier libraries have been deleted
            List<Carrier_Library__c> carrierLibrariesAfterDelete = [SELECT Id FROM Carrier_Library__c WHERE Id IN :carrierLibrariesToDelete];
            System.assertEquals(0, carrierLibrariesAfterDelete.size(), 'Carrier Libraries should be deleted.');
        }

    }
}