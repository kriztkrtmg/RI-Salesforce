@IsTest
public class RI_PolicyRetentionForXDateScheduler_TEST {
	private static Id profileId = [SELECT Id FROM Profile WHERE Name = 'RNG Producer'].Id;

	@TestSetup
	static void setupTestData() {
		// Create an Account
		Account testAccount = RI_TestUtility.createAccount('Test Account');
		insert testAccount;

		// Create an Account Manager (User)
		User accountManager = RI_TestUtility.createUser('Test', 'UserA', profileId);
		accountManager.Username = 'test.test@renegadeinsurance.com.test';
		accountManager.Email = 'test.test@renegadeinsurance.com';
		accountManager.VRNA__Account_Manager__c = true;
		accountManager.Id = null;

		insert accountManager;

		// Create a Policy with the required fields
		VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, null, false);
		testPolicy.VRNA__Next_X_Date__c = Date.today();
		testPolicy.VRNA__Account__c = testAccount.Id;
		testPolicy.VRNA__Account_Manager__c = accountManager.Id;
		testPolicy.Id = null;
		testPolicy.VRNA__Agency__c = null;
		testPolicy.VRNA__Branch__c = null;

		insert testPolicy;
	}

	@IsTest
	static void testBatchExecution() {
		Test.startTest();

		// Start the batch process
		RI_PolicyRetentionForXDateScheduler batch = new RI_PolicyRetentionForXDateScheduler();
		Database.executeBatch(batch);

		Test.stopTest();

		// Assert that the email messages were sent
		List<EmailMessage> sentEmails = [SELECT Id FROM EmailMessage];
		System.assertEquals(1, sentEmails.size(), 'One email should have been sent');
	}
}
