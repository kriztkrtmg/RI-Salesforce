@isTest
public class RI_User_UpdateProfile_TEST {
	@isTest
	static void testBatch() {
		User adminUser = RI_TestUtility.createAdminUser();

		Id verunaLiteUserId = [SELECT Id FROM Profile WHERE Name = 'Veruna Lite User'].Id;
		Id rngProducerId = [SELECT Id FROM Profile WHERE Name = 'RNG Producer'].Id;

		// Create test data - Users with initial profile
		User testUser1 = RI_TestUtility.createUser('Test', 'User1', verunaLiteUserId);
		testUser1.Id = null;

		User testUser2 = RI_TestUtility.createUser('Test', 'User2', verunaLiteUserId);
		testUser2.Id = null;

		insert testUser1;
		insert testUser2;

		System.runAs(adminUser) {
			// Start the test
			Test.startTest();

			// Instantiate the batch class
			RI_User_UpdateProfile batchInstance = new RI_User_UpdateProfile('Veruna Lite User', 'RNG Producer');

			// Execute the batch
			Database.executeBatch(batchInstance);

			// Stop the test
			Test.stopTest();

			// Verify results
			testUser1 = [SELECT Id, ProfileId FROM User WHERE Id = :testUser1.Id];
			testUser2 = [SELECT Id, ProfileId FROM User WHERE Id = :testUser2.Id];
			System.assertEquals(rngProducerId, testUser1.ProfileId, 'Profile should be updated for test user 1');
			System.assertEquals(rngProducerId, testUser2.ProfileId, 'Profile should be updated for test user 2');
		}
	}
}
