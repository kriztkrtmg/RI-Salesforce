@IsTest
public class RI_PolicyRenewalReminderScheduler_TEST {
	private static Id profileId = [SELECT Id FROM Profile WHERE Name = 'RNG Producer'].Id;

	@TestSetup
	static void setupTestData() {
		// Create an Account
		Account testAccount = RI_TestUtility.createAccount('Test Account');
		insert testAccount;

		OrgWideEmailAddress[] addresses = [SELECT Id, Address FROM OrgWideEmailAddress LIMIT 1];

		// Create an Account Manager (User)
		User accountManager = RI_TestUtility.createUser('Test', 'UserA', profileId);
		accountManager.Username = 'test.test@renegadeinsurance.com.test';
		accountManager.Email = addresses[0].Address;
		accountManager.VRNA__Account_Manager__c = true;
		accountManager.Id = null;

		insert accountManager;

		User accountManager2 = RI_TestUtility.createUser('Test', 'UserA', profileId);
		accountManager2.Username = 'test.test2@renegadeinsurance.com.test';
		accountManager2.Email = 'test.test2@renegadeinsurance.com';
		accountManager2.VRNA__Account_Manager__c = true;
		accountManager2.Id = null;

		insert accountManager2;

		// Create a Policy with the required fields
		VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, null, false);
		testPolicy.VRNA__Expiration_Date__c = Date.today().addDays(60);
		testPolicy.VRNA__Account__c = testAccount.Id;
		testPolicy.VRNA__Account_Manager__c = accountManager.Id;
		testPolicy.Id = null;
		testPolicy.VRNA__Agency__c = null;
		testPolicy.VRNA__Branch__c = null;
		testPolicy.VRNA__Department__c = 'Personal';

		insert testPolicy;

		VRNA__Policy__c testPolicy2 = RI_TestUtility.createPolicy(testAccount.Id, null, false);
		testPolicy2.VRNA__Expiration_Date__c = Date.today().addDays(60);
		testPolicy2.VRNA__Account__c = testAccount.Id;
		testPolicy2.VRNA__Account_Manager__c = accountManager2.Id;
		testPolicy2.Id = null;
		testPolicy2.VRNA__Agency__c = null;
		testPolicy2.VRNA__Branch__c = null;
		testPolicy2.RecordTypeId = Schema.SObjectType.VRNA__Policy__c.getRecordTypeInfosByDeveloperName()
			.get('Written_P_and_C')
			.getRecordTypeId();
		testPolicy2.VRNA__Department__c = 'Commercial';
		testPolicy2.VRNA__Policy_Type__c = 'Commercial Fire';

		insert testPolicy2;

		VRNA__Policy__c testPolicy3 = RI_TestUtility.createPolicy(testAccount.Id, null, false);
		testPolicy3.VRNA__Expiration_Date__c = Date.today().addDays(60);
		testPolicy3.VRNA__Account__c = testAccount.Id;
		testPolicy3.VRNA__Account_Manager__c = accountManager.Id;
		testPolicy3.VRNA__Agency__c = null;
		testPolicy3.VRNA__Branch__c = null;
		testPolicy3.VRNA__Status__c = 'Cancelled';
		testPolicy3.VRNA__Department__c = 'Personal';
		testPolicy3.Id = null;

		insert testPolicy3;
	}

	@IsTest
	static void testBatchExecution() {
		Test.startTest();

		// Start the batch process
		RI_PolicyRenewalReminderScheduler batch = new RI_PolicyRenewalReminderScheduler();
		Database.executeBatch(batch);

		Test.stopTest();

		// Assert that the email messages were sent
		List<EmailMessage> sentEmails = [SELECT Id FROM EmailMessage];
		System.assertEquals(2, sentEmails.size(), 'Two email should have been sent');
	}
}
