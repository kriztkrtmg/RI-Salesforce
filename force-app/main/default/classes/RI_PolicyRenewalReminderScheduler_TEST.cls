@IsTest
public class RI_PolicyRenewalReminderScheduler_TEST {
	private static Id profileId = [SELECT Id FROM Profile WHERE Name = 'RNG Producer'].Id;

	@TestSetup
	static void setupTestData() {
		List<VRNA__Policy__c> policiesToInsert = new List<VRNA__Policy__c>();
		// Create Accounts
		Account testAccount = RI_TestUtility.createAccount('Test Account');
		insert testAccount;

		Account testAccount2 = RI_TestUtility.createAccountCL('Test Account2');
		testAccount2.VRNA__Email__c = 'testaccount2@email.com';
		testAccount2.Phone = '9878746718';
		insert testAccount2;

		Account testAccount3 = RI_TestUtility.createAccountCL('Test Account3');
		insert testAccount3;

		List<Contact> contacts = [SELECT Id FROM Contact WHERE accountId = :testAccount2.Id];

		for (Contact contact : contacts) {
			contact.accountId = null;
		}
		update contacts;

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

		// Policy test that will send an email
		VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, null, false);
		testPolicy.VRNA__Expiration_Date__c = Date.today().addDays(60);
		testPolicy.VRNA__Account__c = testAccount.Id;
		testPolicy.VRNA__Account_Manager__c = accountManager.Id;
		testPolicy.VRNA__Agency__c = null;
		testPolicy.VRNA__Branch__c = null;
		testPolicy.VRNA__Department__c = 'Personal';
		testPolicy.Id = null;

		policiesToInsert.add(testPolicy);

		// Failed email test: where account mannager is missing email address
		VRNA__Policy__c testPolicy1 = RI_TestUtility.createPolicy(testAccount.Id, null, false);
		testPolicy1.VRNA__Expiration_Date__c = Date.today().addDays(60);
		testPolicy1.VRNA__Account__c = testAccount.Id;
		testPolicy1.VRNA__Account_Manager__c = accountManager2.Id;
		testPolicy1.VRNA__Agency__c = null;
		testPolicy1.VRNA__Branch__c = null;
		testPolicy1.VRNA__Department__c = 'Personal';
		testPolicy1.Id = null;

		policiesToInsert.add(testPolicy1);

		// Failed email test: where commercial line having 60 days expiration date instead 90 days
		VRNA__Policy__c testPolicy2 = RI_TestUtility.createPolicy(testAccount.Id, null, false);
		testPolicy2.VRNA__Expiration_Date__c = Date.today().addDays(60);
		testPolicy2.VRNA__Account__c = testAccount3.Id;
		testPolicy2.VRNA__Account_Manager__c = accountManager.Id;
		testPolicy2.VRNA__Agency__c = null;
		testPolicy2.VRNA__Branch__c = null;
		testPolicy2.RecordTypeId = Schema.SObjectType.VRNA__Policy__c.getRecordTypeInfosByDeveloperName()
			.get('Written_P_and_C')
			.getRecordTypeId();
		testPolicy2.VRNA__Department__c = 'Commercial';
		testPolicy2.VRNA__Policy_Type__c = 'Commercial Fire';
		testPolicy2.Id = null;

		policiesToInsert.add(testPolicy2);

		// Failed email test: where policy status is cancelled
		VRNA__Policy__c testPolicy3 = RI_TestUtility.createPolicy(testAccount.Id, null, false);
		testPolicy3.VRNA__Expiration_Date__c = Date.today().addDays(60);
		testPolicy3.VRNA__Account__c = testAccount.Id;
		testPolicy3.VRNA__Account_Manager__c = accountManager.Id;
		testPolicy3.VRNA__Agency__c = null;
		testPolicy3.VRNA__Branch__c = null;
		testPolicy3.VRNA__Status__c = 'Cancelled';
		testPolicy3.VRNA__Department__c = 'Personal';
		testPolicy3.Id = null;

		policiesToInsert.add(testPolicy3);

		// Success email test: Email should be sent
		VRNA__Policy__c testPolicy4 = RI_TestUtility.createPolicy(testAccount.Id, null, false);
		testPolicy4.VRNA__Expiration_Date__c = Date.today().addDays(90);
		testPolicy4.VRNA__Account__c = testAccount3.Id;
		testPolicy4.VRNA__Account_Manager__c = accountManager.Id;
		testPolicy4.VRNA__Agency__c = null;
		testPolicy4.VRNA__Branch__c = null;
		testPolicy4.RecordTypeId = Schema.SObjectType.VRNA__Policy__c.getRecordTypeInfosByDeveloperName()
			.get('Written_P_and_C')
			.getRecordTypeId();
		testPolicy4.VRNA__Department__c = 'Commercial';
		testPolicy4.VRNA__Policy_Type__c = 'Commercial Fire';
		testPolicy4.Id = null;

		policiesToInsert.add(testPolicy4);

		// Failed email test: where commercial line missing account manager
		VRNA__Policy__c testPolicy5 = RI_TestUtility.createPolicy(testAccount.Id, null, false);
		testPolicy5.VRNA__Expiration_Date__c = Date.today().addDays(90);
		testPolicy5.VRNA__Account__c = testAccount3.Id;
		testPolicy5.VRNA__Agency__c = null;
		testPolicy5.VRNA__Branch__c = null;
		testPolicy5.RecordTypeId = Schema.SObjectType.VRNA__Policy__c.getRecordTypeInfosByDeveloperName()
			.get('Written_P_and_C')
			.getRecordTypeId();
		testPolicy5.VRNA__Department__c = 'Commercial';
		testPolicy5.VRNA__Policy_Type__c = 'Commercial Fire';
		testPolicy5.Id = null;

		policiesToInsert.add(testPolicy5);

		// Failed email test: where commercial line missing contact
		VRNA__Policy__c testPolicy6 = RI_TestUtility.createPolicy(testAccount.Id, null, false);
		testPolicy6.VRNA__Expiration_Date__c = Date.today().addDays(90);
		testPolicy6.VRNA__Account__c = testAccount2.Id;
		testPolicy6.VRNA__Account_Manager__c = accountManager.Id;
		testPolicy6.VRNA__Agency__c = null;
		testPolicy6.VRNA__Branch__c = null;
		testPolicy6.RecordTypeId = Schema.SObjectType.VRNA__Policy__c.getRecordTypeInfosByDeveloperName()
			.get('Written_P_and_C')
			.getRecordTypeId();
		testPolicy6.VRNA__Department__c = 'Commercial';
		testPolicy6.VRNA__Policy_Type__c = 'Commercial Fire';
		testPolicy6.Id = null;

		policiesToInsert.add(testPolicy6);

		insert policiesToInsert;
	}

	@IsTest
	static void testBatchExecution() {
		Test.startTest();

		// Start the batch process
		RI_PolicyRenewalReminderScheduler batch = new RI_PolicyRenewalReminderScheduler();
		Database.executeBatch(batch);

		Test.stopTest();

		List<VRNA__Policy__c> testPolicies = [SELECT Id FROM VRNA__Policy__c];
		System.assertEquals(7, testPolicies.size(), 'Four policies should have been created');

		// Assert that the email messages were sent
		List<EmailMessage> sentEmails = [SELECT Id FROM EmailMessage];
		System.assertEquals(2, sentEmails.size(), 'Two email should have been sent');
	}
}
