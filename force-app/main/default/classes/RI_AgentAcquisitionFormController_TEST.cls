@isTest
public class RI_AgentAcquisitionFormController_TEST {
	@testSetup
	static void setup() {
		Account account = RI_TestUtility.createAccount('Test');
		insert account;

		Contact contact = RI_TestUtility.createContact();
		contact.AccountId = account.Id;
		insert contact;
	}

	@isTest
	static void testCreateAgentAcquisitionOutreachForm() {
		// Retrieve the test Account
		Account testAccount = [SELECT Id FROM Account LIMIT 1];

		// Call the private method indirectly by invoking getOrCreateAgentAcquisitionOutreachForm
		Test.startTest();
		String result = RI_AgentAcquisitionFormController.getOrCreateAgentAcquisitionOutreachForm(testAccount.Id);
		Test.stopTest();

		// Assert that an Outreach__c record was created
		Outreach__c createdOutreach = [
			SELECT Id, Account__c, Contact__c, Product_Type__c, Insurance_Type__c, FlowType__c
			FROM Outreach__c
			WHERE Account__c = :testAccount.Id
		];

		System.assertNotEquals(null, createdOutreach, 'Outreach record should have been created');
		System.assertEquals('AGENT_ACQUISITION_FORM', createdOutreach.Product_Type__c, 'Product_Type__c should match');
		System.assertEquals('DEFAULT', createdOutreach.Insurance_Type__c, 'Insurance_Type__c should match');
		System.assertEquals('AGENT_ACQUISITION', createdOutreach.FlowType__c, 'FlowType__c should match');
	}

	@isTest
	static void testGetOrCreateAgentAcquisitionOutreachForm() {
		// Retrieve the test Account
		Account testAccount = [SELECT Id FROM Account LIMIT 1];

		// Call the method to create an Outreach__c record
		Test.startTest();
		String result = RI_AgentAcquisitionFormController.getOrCreateAgentAcquisitionOutreachForm(testAccount.Id);
		Test.stopTest();

		// Assert that the Outreach__c record URL was returned
		Outreach__c createdOutreach = [SELECT Id, Outreach_URL__c FROM Outreach__c WHERE Account__c = :testAccount.Id];
		System.assertNotEquals(null, createdOutreach, 'Outreach record should have been created');
		System.assertEquals(
			createdOutreach.Outreach_URL__c,
			result,
			'The returned URL should match the Outreach__c URL'
		);
	}

	@isTest
	static void testNoAccountIdProvided() {
		// Call the method with a null Account Id
		Test.startTest();
		String result = RI_AgentAcquisitionFormController.getOrCreateAgentAcquisitionOutreachForm(null);
		Test.stopTest();

		// Assert that no record was created
		List<Outreach__c> outreaches = [SELECT Id FROM Outreach__c];
		System.assertEquals(0, outreaches.size(), 'No Outreach__c record should be created when AccountId is null');
		System.assertEquals(null, result, 'The result should be null when AccountId is null');
	}
}
