@IsTest
private class RI_ProposalEmailHelper_TEST {
	@testSetup
	static void setupTestData() {
		Account account = RI_TestUtility.createAccount('Test Account');
		insert account;

		Account carrier = RI_TestUtility.createCarrierAccount('Test Carrier Account');
		insert carrier;

		// Create a Policy
		VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(account.Id, null, false);
		insert testPolicy;

		Contact contact = [SELECT Id FROM Contact WHERE AccountId = :account.Id LIMIT 1];

		// Create Proposals
		List<Proposed_Carrier__c> proposals = new List<Proposed_Carrier__c>();
		for (Integer i = 0; i < 3; i++) {
			proposals.add(
				new Proposed_Carrier__c(
					Carrier_Name__c = carrier.Id,
					Premium__c = 100 * i,
					Policy__c = testPolicy.Id,
					Comments__c = 'Test comments'
				)
			);
		}
		insert proposals;

		// Create Coverages
		List<Proposed_Coverage__c> coverages = new List<Proposed_Coverage__c>();
		for (Proposed_Carrier__c proposal : proposals) {
			coverages.add(
				new Proposed_Coverage__c(
					Proposed_Carrier__c = proposal.Id,
					Coverage_Value__c = String.valueOf(1000),
					Coverage_Type__c = 'Dwelling Limit'
				)
			);
		}
		insert coverages;

		Renegade_Org_Settings__c settings = new Renegade_Org_Settings__c(Renegade_Base_URL__c = 'https://example.com');
		insert settings;

		RI_Crypto_Key__c cryptoSetting = new RI_Crypto_Key__c();
		cryptoSetting.Key__c = 'ahQG8T9cIqXGXUw6HmT88E7qu24kYKi4RCjEVqVBoik=';
		insert cryptoSetting;
	}

	@IsTest
	static void testGenerateEmailPreview_ValidInput() {
		Contact testContact = [SELECT Id FROM Contact LIMIT 1];
		VRNA__Policy__c testPolicy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];
		Proposed_Carrier__c testProposal = [
			SELECT Id, Name, Carrier_Name__c, Carrier_Name__r.Name, Premium__c, Comments__c
			FROM Proposed_Carrier__c
			LIMIT 1
		];

		// Setup test data
		List<Map<String, String>> selectedProposals = new List<Map<String, String>>{
			new Map<String, String>{
				'CarrierName' => testProposal.Carrier_Name__r.Name,
				'Premium__c' => String.valueOf(1000),
				'Id' => testProposal.Id
			}
		};

		String policyId = testPolicy.Id;
		Id contactId = testContact.Id;

		List<Map<String, String>> additionalParams = new List<Map<String, String>>{
			new Map<String, String>{
				'introductoryComment' => 'Custom intro text',
				'recommendationText' => 'Custom recommendation text'
			}
		};

		Map<String, List<String>> docIds = new Map<String, List<String>>{
			testProposal.Id => new List<String>{ 'doc1', 'doc2' }
		};

		// Call method under test
		RI_ProposalEmailHelper.EmailMessage result = RI_ProposalEmailHelper.generateEmailPreview(
			selectedProposals,
			additionalParams,
			policyId,
			contactId,
			docIds
		);

		// Verify result
		System.assertNotEquals(null, result, 'EmailMessage should not be null');
	}

	@IsTest
	static void testGenerateEmailPreview_InvalidInput() {
		// Call method with invalid inputs
		RI_ProposalEmailHelper.EmailMessage result = RI_ProposalEmailHelper.generateEmailPreview(
			null,
			null,
			null,
			null,
			null
		);

		// Verify result
		System.assertEquals(null, result, 'EmailMessage should be null for invalid inputs');
	}
}
