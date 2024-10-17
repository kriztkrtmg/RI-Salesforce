@IsTest
public class RI_PolicyRenewalReminderScheduler_TEST {
	private static Id profileId = [SELECT Id FROM Profile WHERE Name = 'RNG Producer'].Id;

	@IsTest
	static void testFailed() {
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
		User accountManager = RI_TestUtility.createUser('Test', 'User', profileId);
		accountManager.Username = 'test.test@renegadeinsurance.com.test';
		accountManager.Email = addresses[0].Address;
		accountManager.VRNA__Account_Manager__c = true;
		accountManager.Id = null;

		insert accountManager;

		User accountManager2 = RI_TestUtility.createUser('Test', 'User2', profileId);
		accountManager2.Username = 'test.test2@renegadeinsurance.com.test';
		accountManager2.Email = 'test.test2@renegadeinsurance.com';
		accountManager2.VRNA__Account_Manager__c = true;
		accountManager2.Id = null;

		insert accountManager2;

		User accountManager3 = RI_TestUtility.createUser('Test', 'User3', profileId);
		accountManager3.Username = 'test.test3@renegadeinsurance.com.test';
		accountManager3.Email = 'test.test3@renegadeinsurance.com';
		accountManager3.VRNA__Account_Manager__c = true;
		accountManager3.Id = null;

		insert accountManager3;

		List<User> accountManagerUser = [SELECT Id, X18_Digit_ID__c FROM User WHERE ID = :accountManager3.Id LIMIT 1];

		Account employeeAccount = RI_TestUtility.createAccountCL('Test Employee account');
		employeeAccount.RecordTypeId = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName()
			.get('Employee')
			.getRecordTypeId();
		employeeAccount.VRNA__Termination_Date__c = Date.today().addDays(360);
		employeeAccount.VRNA__Active__c = 'Yes';
		employeeAccount.VRNA__Producers_User_Record__c = accountManagerUser[0].X18_Digit_ID__c;
		employeeAccount.Is_Self_Service_Producer__c = true;

		insert employeeAccount;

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

		// Failed email test: where Is_Self_Service_Producer__c is true
		VRNA__Policy__c testPolicy4 = RI_TestUtility.createPolicy(testAccount.Id, null, false);
		testPolicy4.VRNA__Expiration_Date__c = Date.today().addDays(60);
		testPolicy4.VRNA__Account__c = testAccount.Id;
		testPolicy4.VRNA__Account_Manager__c = accountManager3.Id;
		testPolicy4.VRNA__Agency__c = null;
		testPolicy4.VRNA__Branch__c = null;
		testPolicy4.VRNA__Department__c = 'Personal';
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

		Test.startTest();

		// Start the batch process
		RI_PolicyRenewalReminderScheduler batch = new RI_PolicyRenewalReminderScheduler();
		Database.executeBatch(batch);

		Test.stopTest();

		List<VRNA__Policy__c> testPolicies = [SELECT Id FROM VRNA__Policy__c];
		System.assertEquals(5, testPolicies.size(), '5 policies should have been created');

		// Assert that the email messages were sent
		List<EmailMessage> sentEmails = [SELECT Id FROM EmailMessage];
		System.assertEquals(0, sentEmails.size(), 'No email should have been sent');
	}

	@IsTest
	static void testSucess() {
		List<VRNA__Policy__c> policiesToInsert = new List<VRNA__Policy__c>();
		// Create Accounts
		Account testAccount = RI_TestUtility.createAccount('Test Account');
		insert testAccount;

		Account testAccount1 = RI_TestUtility.createAccountCL('Test Account1');
		insert testAccount1;

		Account employeeAccount = RI_TestUtility.createAccountCL('Test Employee account');
		employeeAccount.RecordTypeId = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName()
			.get('Employee')
			.getRecordTypeId();
		employeeAccount.VRNA__Termination_Date__c = Date.today().addDays(360);
		employeeAccount.VRNA__Active__c = 'Yes';
		insert employeeAccount;

		OrgWideEmailAddress[] addresses = [SELECT Id, Address FROM OrgWideEmailAddress LIMIT 1];

		// Create an Account Manager (User)
		User accountManager = RI_TestUtility.createUser('Test', 'UserA', profileId);
		accountManager.Username = 'test.test@renegadeinsurance.com.test';
		accountManager.Email = addresses[0].Address;
		accountManager.VRNA__Account_Manager__c = true;
		accountManager.Id = null;

		insert accountManager;

		List<User> accountManagerUser = [SELECT Id, X18_Digit_ID__c FROM User WHERE ID = :accountManager.Id LIMIT 1];

		employeeAccount.VRNA__Producers_User_Record__c = accountManagerUser[0].X18_Digit_ID__c;
		update employeeAccount;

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

		// Success email test: Email should be sent
		VRNA__Policy__c testPolicy4 = RI_TestUtility.createPolicy(testAccount.Id, null, false);
		testPolicy4.VRNA__Expiration_Date__c = Date.today().addDays(90);
		testPolicy4.VRNA__Account__c = testAccount1.Id;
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

		insert policiesToInsert;

		Test.startTest();

		// Start the batch process
		RI_PolicyRenewalReminderScheduler batch = new RI_PolicyRenewalReminderScheduler();
		Database.executeBatch(batch);

		Test.stopTest();

		List<VRNA__Policy__c> testPolicies = [SELECT Id FROM VRNA__Policy__c];
		System.assertEquals(2, testPolicies.size(), '2 policies should have been created');

		// Assert that the email messages were sent
		List<EmailMessage> sentEmails = [SELECT Id FROM EmailMessage];
		System.assertEquals(2, sentEmails.size(), '2 emails should have been sent');
	}
}
