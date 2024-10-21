@isTest
public class RI_ProposedCarrier_TEST {
	@isTest
	public static void testProposedCarrier() {
		String wonErrorMessage = RI_ProposedCarrier.wonErrorMessage;
		String proposalPolicyErrorMessage = RI_ProposedCarrier.proposalPolicyErrorMessage;
		Account account = RI_TestUtility.createAccount('Test Account');
		Account carrierAccountOne = RI_TestUtility.createCarrierAccount('Carrier1 Account');
		Account carrierAccountTwo = RI_TestUtility.createCarrierAccount('Carrier2 Account');
		List<Account> accountsToInsert = new List<Account>{ account, carrierAccountOne, carrierAccountTwo };
		insert accountsToInsert;

		VRNA__Policy__c policy = RI_TestUtility.createPolicy(account.Id, 'Quoting', false);
		policy.VRNA__House__c = true;
		policy.VRNA__Expiration_Date__c = Date.today().addDays(10);
		policy.VRNA__Agency__c = null;
		policy.VRNA__Branch__c = null;
		insert policy;

		/* 1: Verification of blocking policy update to Proposal stage if policy doesn't have
         	related Proposed Carrier records with "Proposed to Insured" or "Won" or "Rejected by Insured" status.
        */

		// When there is no related Proposed Carrier records.
		try {
			policy.VRNA__Status__c = 'Proposal';
			update policy;
			Assert.fail('The policy update did not throw an exception as expected.');
		} catch (Exception e) {
			Assert.isTrue(
				e.getMessage().contains(proposalPolicyErrorMessage),
				'The exception message does not contain the expected validation error message.'
			);
		}

		policy = [
			SELECT Id, VRNA__Status__c
			FROM VRNA__Policy__c
			WHERE Id = :policy.Id
		];

		System.assertEquals(
			'Quoting',
			policy.VRNA__Status__c,
			'Policy status should be Quoting because update failed by validation.'
		);

		// When there is related Proposed Carrier record but not "Proposed to Insured" or "Won" or "Rejected by Insured" status.
		Proposed_Carrier__c proposedCarrierOne = RI_TestUtility.createProposedCarrier(carrierAccountOne.Id, policy.Id);
		insert proposedCarrierOne;

		try {
			policy.VRNA__Status__c = 'Proposal';
			update policy;
			Assert.fail('The policy update did not throw an exception as expected.');
		} catch (Exception e) {
			Assert.isTrue(
				e.getMessage().contains(proposalPolicyErrorMessage),
				'The exception message does not contain the expected validation error message.'
			);
		}

		policy = [
			SELECT Id, VRNA__Status__c
			FROM VRNA__Policy__c
			WHERE Id = :policy.Id
		];

		System.assertEquals(
			'Quoting',
			policy.VRNA__Status__c,
			'Policy status should be Quoting because update failed by validation.'
		);

		/* 2: Verification of allowing policy update to Proposal stage if policy have
         	related Proposed Carrier records with "Proposed to Insured" or "Won" or "Rejected by Insured" status.
        */
		proposedCarrierOne.Status__c = 'Proposed to Insured';
		update proposedCarrierOne;
		policy.VRNA__Status__c = 'Proposal';
		update policy;

		System.assertEquals(
			'Proposal',
			policy.VRNA__Status__c,
			'Policy status should be Proposal because update should success.'
		);

		/* 3: Verification of blocking Proposed Carrier record insertion with Won status for a policy
			if there is already one.
		 */
		proposedCarrierOne.Status__c = 'Won';
		update proposedCarrierOne;
		Proposed_Carrier__c proposedCarrierTwo = RI_TestUtility.createProposedCarrier(carrierAccountTwo.Id, policy.Id);

		try {
			proposedCarrierTwo.Status__c = 'Won';
			insert proposedCarrierTwo;
			Assert.fail('The policy insert did not throw an exception as expected.');
		} catch (Exception e) {
			Assert.isTrue(
				e.getMessage().contains(wonErrorMessage),
				'The exception message does not contain the expected validation error message.'
			);
		}

		List<Proposed_Carrier__c> proposedCarrier = [
			SELECT Id, Status__c, Policy__c
			FROM Proposed_Carrier__c
			WHERE Policy__c = :policy.Id AND Status__c = 'Won'
		];

		Assert.areEqual(
			1,
			proposedCarrier.size(),
			'Expected only one Proposed Carrier record with Won status for a policy'
		);

		/* 4: Verification of blocking Proposed Carrier record update with Won status for a policy
			if there is already one.
		 */

		proposedCarrierTwo.Status__c = 'Proposed to Insured';
		insert proposedCarrierTwo;
		try {
			proposedCarrierTwo.Status__c = 'Won';
			update proposedCarrierTwo;
			Assert.fail('The policy update did not throw an exception as expected.');
		} catch (Exception e) {
			Assert.isTrue(
				e.getMessage().contains(wonErrorMessage),
				'The exception message does not contain the expected validation error message.'
			);
		}

		proposedCarrier = [
			SELECT Id, Status__c, Policy__c
			FROM Proposed_Carrier__c
			WHERE Policy__c = :policy.Id AND Status__c = 'Won'
		];
		Assert.areEqual(
			1,
			proposedCarrier.size(),
			'Expected only one Proposed Carrier record with Won status for a policy'
		);

		/* 5: Verification of policy record's issuing carrier and initial premium amount
         	updated with Proposed Carrier record which is Won (Needed regardless of policy stage).
			Since issuing carrier and initial premium amount is read only field, its needed to populate these fields
			as per UX such that user can fill Billing Company because selection of Billing Company is done based on
			selection of issuing carrier.
		 */
		proposedCarrierOne.Status__c = 'Proposed to Insured';
		update proposedCarrierOne;
		Proposed_Carrier__c proposedCarrierThree = RI_TestUtility.createProposedCarrier(
			carrierAccountTwo.Id,
			policy.Id
		);
		proposedCarrierThree.Status__c = 'Won';
		proposedCarrierThree.Premium__c = 1234;
		insert proposedCarrierThree;

		policy = [
			SELECT Id, VRNA__Issuing_Carrier__c, VRNA__Initial_Premium_Amount__c
			FROM VRNA__Policy__c
			WHERE Id = :policy.Id
		];

		// When inserting Won Proposed Carrier
		System.assertEquals(
			policy.VRNA__Issuing_Carrier__c,
			proposedCarrierThree.Carrier_Name__c,
			'Won Proposal Carrier should be Issuing Carrier of Policy'
		);

		System.assertEquals(
			policy.VRNA__Initial_Premium_Amount__c,
			proposedCarrierThree.Premium__c,
			'Premium amount of Won Proposal Carrier should be Initial Premium Amount of Policy'
		);

		// When Proposed Carrier is updated to Won
		proposedCarrierThree.Status__c = 'Proposed to Insured';
		update proposedCarrierThree;
		proposedCarrierOne.Status__c = 'Won';
		proposedCarrierOne.Premium__c = 123;
		update proposedCarrierOne;

		policy = [
			SELECT Id, VRNA__Issuing_Carrier__c, VRNA__Initial_Premium_Amount__c
			FROM VRNA__Policy__c
			WHERE Id = :policy.Id
		];

		System.assertEquals(
			policy.VRNA__Issuing_Carrier__c,
			proposedCarrierOne.Carrier_Name__c,
			'Won Proposal Carrier should be Issuing Carrier of Policy'
		);

		System.assertEquals(
			policy.VRNA__Initial_Premium_Amount__c,
			proposedCarrierOne.Premium__c,
			'Premium amount of Won Proposal Carrier should be Initial Premium Amount of Policy'
		);
        
        /*
         	When Issuing Carrier or Premium is updated for a Won record, need to update on the policy.
			This doesn't break the process because process will eventually take the values of the record
			which is marked Won. This is nothing but needed to do just to reflect on UI.
		*/
        
        proposedCarrierOne.Carrier_Name__c = carrierAccountTwo.Id;
        update proposedCarrierOne;
        
        policy = [
			SELECT Id, VRNA__Issuing_Carrier__c, VRNA__Initial_Premium_Amount__c
			FROM VRNA__Policy__c
			WHERE Id = :policy.Id
		];

		System.assertEquals(
			policy.VRNA__Issuing_Carrier__c,
			proposedCarrierOne.Carrier_Name__c,
			'Won Proposal Carrier should be Issuing Carrier of Policy'
		);
        
        proposedCarrierOne.Premium__c = 300;
        update proposedCarrierOne;
        
        policy = [
			SELECT Id, VRNA__Issuing_Carrier__c, VRNA__Initial_Premium_Amount__c
			FROM VRNA__Policy__c
			WHERE Id = :policy.Id
		];
        
        System.assertEquals(
			policy.VRNA__Initial_Premium_Amount__c,
			proposedCarrierOne.Premium__c,
			'Premium amount of Won Proposal Carrier should be Initial Premium Amount of Policy'
		);
	}
}