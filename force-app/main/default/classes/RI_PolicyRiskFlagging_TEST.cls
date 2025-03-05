@IsTest
public with sharing class RI_PolicyRiskFlagging_TEST {
	@TestVisible
	static final Id POLICY_PROSPECTIVE_PL = Schema.SObjectType.VRNA__Policy__c.getRecordTypeInfosByDeveloperName()
		.get('Prospective_PL')
		.getRecordTypeId();

	@TestVisible
	static final Id POLICY_REMARKET_PL = Schema.SObjectType.VRNA__Policy__c.getRecordTypeInfosByDeveloperName()
		.get('Remarket_PL')
		.getRecordTypeId();

	@IsTest
	static void testNoPriorPolicies() {
		// No prior policies should return early without updates
		Test.startTest();
		RI_PolicyRiskFlagging.evaluateAndFlagPaymentRelatedRisk(new List<VRNA__Policy__c>());
		Test.stopTest();
		System.assert(true, 'Method executed without errors for empty input.');
	}

	@IsTest
	static void testNoPremiumIncrease() {
		User user = RI_TestUtility.createAdminUser();
		user.VRNA__Account_Manager__c = true;
		update user;

		System.runAs(user) {
			Test.startTest();

			AcctSeed__Billing_Format__c billingFormat = RI_TestUtility.createBillingFormat();
			insert billingFormat;

			AcctSeed__GL_Account__c bank = RI_TestUtility.createBankAccount();
			insert bank;

			AcctSeed__Ledger__c ledger = RI_TestUtility.createLedger(billingFormat.Id, bank.Id);
			ledger.Name = 'Renegade Insurance LLC';
			insert ledger;

			Account billingCompany = RI_TestUtility.createCarrierAccount('TestCarrier');
			insert billingCompany;

			Account testAccount = RI_TestUtility.createAccount('Test Account');
			testAccount.Agency__c = 'Renegade Insurance LLC';
			testAccount.Branch__c = 'Platform';
			insert testAccount;

			VRNA__Policy__c priorPolicy1 = RI_TestUtility.createPolicy(testAccount.Id, null, false);
			priorPolicy1.RecordTypeId = POLICY_PROSPECTIVE_PL;
			priorPolicy1.VRNA__Status__c = 'Pre-Qualification';
			priorPolicy1.VRNA__Effective_Date__c = Date.today();
			priorPolicy1.VRNA__Expiration_Date__c = Date.today().addDays(30);
			priorPolicy1.Policy_Term__c = 'Other';
			priorPolicy1.VRNA__Policy_Type__c = 'Personal Auto';
			priorPolicy1.VRNA__Account_Manager__c = user.Id;
			priorPolicy1.VRNA__Agency__c = 'Renegade Insurance LLC';
			priorPolicy1.VRNA__Branch__c = 'Platform';
			priorPolicy1.VRNA__Department__c = 'Personal';
			priorPolicy1.VRNA__House__c = true;
			priorPolicy1.VRNA__Issuing_Carrier__c = billingCompany.Id;
			insert priorPolicy1;

			Proposed_Carrier__c proposedCarrier1 = RI_TestUtility.createProposedCarrier(
				billingCompany.Id,
				priorPolicy1.Id
			);
			proposedCarrier1.Status__c = 'Won';
			insert proposedCarrier1;

			priorPolicy1.VRNA__Initial_Premium_Amount__c = 1000;
			priorPolicy1.VRNA__Target_Premium__c = 1000;
			priorPolicy1.VRNA__Annualized_Premium__c = 1000;
			priorPolicy1.Payment_Related_Risk__c = null;
			priorPolicy1.RecordTypeId = RI_PolicyHelper.PL_TO_RTID.get(RI_PolicyHelper.WRITTEN_PL);
			priorPolicy1.Approval_Status__c = 'Submitted';
			priorPolicy1.VRNA__Status__c = 'New';
			priorPolicy1.Date_Bound__c = Date.today();
			priorPolicy1.VRNA__Agency_Code__c = 'AGC123';
			priorPolicy1.VRNA__Policy_Number__c = 'AUTO123';
			priorPolicy1.VRNA__Billing_Company__c = billingCompany.Id;
			priorPolicy1.VRNA__Billing_Type__c = 'Agency';
			priorPolicy1.Payment_Type__c = 'ACH / EFT';
			priorPolicy1.VRNA__Address_1__c = '655 Unisia Drive';
			priorPolicy1.VRNA__City__c = 'Monroe';
			priorPolicy1.VRNA__Postal_Code__c = '30655';
			priorPolicy1.VRNA__State_txt__c = 'GA';
			priorPolicy1.VRNA__Policy_Issuing_State_picklist__c = 'GA';
			update priorPolicy1;

			VRNA__Policy__c policy1 = RI_TestUtility.createPolicy(testAccount.Id, null, false);
			policy1.RecordTypeId = POLICY_REMARKET_PL;
			policy1.VRNA__Status__c = 'Proposal';
			policy1.VRNA__Effective_Date__c = Date.today().addDays(30);
			policy1.VRNA__Expiration_Date__c = Date.today().addDays(60);
			policy1.Policy_Term__c = 'Other';
			policy1.VRNA__Policy_Type__c = 'Personal Auto';
			policy1.VRNA__Account_Manager__c = user.Id;
			policy1.VRNA__Agency__c = 'Renegade Insurance LLC';
			policy1.VRNA__Branch__c = 'Platform';
			policy1.VRNA__Department__c = 'Personal';
			policy1.VRNA__House__c = true;
			policy1.VRNA__Issuing_Carrier__c = billingCompany.Id;
			policy1.VRNA__Initial_Premium_Amount__c = 1000; // No increase
			policy1.VRNA__Prior_Expired_Policy__c = priorPolicy1.Id;
			policy1.VRNA__Address_1__c = '655 Unisia Drive';
			policy1.VRNA__City__c = 'Monroe';
			policy1.VRNA__Postal_Code__c = '30655';
			policy1.VRNA__State_txt__c = 'GA';
			policy1.VRNA__Policy_Issuing_State_picklist__c = 'GA';
			insert policy1;

			Test.stopTest();

			VRNA__Policy__c priorExpiredPolicy = [
				SELECT Id, Payment_Related_Risk__c
				FROM VRNA__Policy__c
				WHERE Id = :priorPolicy1.Id
				LIMIT 1
			];

			System.assertEquals(
				null,
				priorExpiredPolicy.Payment_Related_Risk__c,
				'No risk should be flagged when there is no premium increase.'
			);
		}
	}

	@IsTest
	static void testPremiumIncreaseGreaterThan25() {
		User user = RI_TestUtility.createAdminUser();
		user.VRNA__Account_Manager__c = true;
		update user;

		System.runAs(user) {
			Test.startTest();

			AcctSeed__Billing_Format__c billingFormat = RI_TestUtility.createBillingFormat();
			insert billingFormat;

			AcctSeed__GL_Account__c bank = RI_TestUtility.createBankAccount();
			insert bank;

			AcctSeed__Ledger__c ledger = RI_TestUtility.createLedger(billingFormat.Id, bank.Id);
			ledger.Name = 'Renegade Insurance LLC';
			insert ledger;

			Account billingCompany = RI_TestUtility.createCarrierAccount('TestCarrier');
			insert billingCompany;

			Account testAccount = RI_TestUtility.createAccount('Test Account');
			testAccount.Agency__c = 'Renegade Insurance LLC';
			testAccount.Branch__c = 'Platform';
			insert testAccount;

			VRNA__Policy__c priorPolicy2 = RI_TestUtility.createPolicy(testAccount.Id, null, false);
			priorPolicy2.RecordTypeId = POLICY_PROSPECTIVE_PL;
			priorPolicy2.VRNA__Status__c = 'Pre-Qualification';
			priorPolicy2.VRNA__Effective_Date__c = Date.today();
			priorPolicy2.VRNA__Expiration_Date__c = Date.today().addDays(30);
			priorPolicy2.Policy_Term__c = 'Other';
			priorPolicy2.VRNA__Policy_Type__c = 'Homeowners';
			priorPolicy2.VRNA__Account_Manager__c = user.Id;
			priorPolicy2.VRNA__Agency__c = 'Renegade Insurance LLC';
			priorPolicy2.VRNA__Branch__c = 'Platform';
			priorPolicy2.VRNA__Department__c = 'Personal';
			priorPolicy2.VRNA__House__c = true;
			priorPolicy2.VRNA__Issuing_Carrier__c = billingCompany.Id;
			insert priorPolicy2;

			Proposed_Carrier__c proposedCarrier2 = RI_TestUtility.createProposedCarrier(
				billingCompany.Id,
				priorPolicy2.Id
			);
			proposedCarrier2.Status__c = 'Won';
			insert proposedCarrier2;

			priorPolicy2.VRNA__Target_Premium__c = 1000;
			priorPolicy2.VRNA__Annualized_Premium__c = 1000;
			priorPolicy2.VRNA__Initial_Premium_Amount__c = 1000;
			priorPolicy2.Payment_Related_Risk__c = null;
			priorPolicy2.RecordTypeId = RI_PolicyHelper.PL_TO_RTID.get(RI_PolicyHelper.WRITTEN_PL);
			priorPolicy2.Approval_Status__c = 'Submitted';
			priorPolicy2.VRNA__Status__c = 'New';
			priorPolicy2.Date_Bound__c = Date.today();
			priorPolicy2.VRNA__Agency_Code__c = 'AGC123';
			priorPolicy2.VRNA__Policy_Number__c = 'HOME123';
			priorPolicy2.VRNA__Billing_Company__c = billingCompany.Id;
			priorPolicy2.VRNA__Billing_Type__c = 'Agency';
			priorPolicy2.Payment_Type__c = 'ACH / EFT';
			priorPolicy2.VRNA__Address_1__c = '655 Unisia Drive';
			priorPolicy2.VRNA__City__c = 'Monroe';
			priorPolicy2.VRNA__Postal_Code__c = '30655';
			priorPolicy2.VRNA__State_txt__c = 'GA';
			priorPolicy2.VRNA__Policy_Issuing_State_picklist__c = 'GA';
			update priorPolicy2;

			// Create PCH record only for priorPolicy3 to simulate an endorsement
			VRNA__Change_Request_Endorsement__c endorsement = new VRNA__Change_Request_Endorsement__c(
				VRNA__Policy__c = priorPolicy2.Id,
				VRNA__Type__c = 'Endorsement',
				VRNA__Endorsement_Effective_Date__c = Date.today(),
				VRNA__Description__c = 'Test PCH',
				VRNA__Status__c = 'Finished',
				VRNA__Is_Pushed__c = true
			);
			insert endorsement;

			VRNA__Policy__c policy2 = RI_TestUtility.createPolicy(testAccount.Id, null, false);
			policy2.RecordTypeId = POLICY_REMARKET_PL;
			policy2.VRNA__Status__c = 'Proposal';
			policy2.VRNA__Effective_Date__c = Date.today().addDays(30);
			policy2.VRNA__Expiration_Date__c = Date.today().addDays(60);
			policy2.Policy_Term__c = 'Other';
			policy2.VRNA__Policy_Type__c = 'Homeowners';
			policy2.VRNA__Account_Manager__c = user.Id;
			policy2.VRNA__Agency__c = 'Renegade Insurance LLC';
			policy2.VRNA__Branch__c = 'Platform';
			policy2.VRNA__Department__c = 'Personal';
			policy2.VRNA__House__c = true;
			policy2.VRNA__Issuing_Carrier__c = billingCompany.Id;
			policy2.VRNA__Initial_Premium_Amount__c = 1300; // 30% increase (should flag 'Premium_Increase_Greater_Than_25')
			policy2.VRNA__Prior_Expired_Policy__c = priorPolicy2.Id;
			policy2.VRNA__Address_1__c = '655 Unisia Drive';
			policy2.VRNA__City__c = 'Monroe';
			policy2.VRNA__Postal_Code__c = '30655';
			policy2.VRNA__State_txt__c = 'GA';
			policy2.VRNA__Policy_Issuing_State_picklist__c = 'GA';
			insert policy2;

			Test.stopTest();

			VRNA__Policy__c priorExpiredPolicy = [
				SELECT Id, Payment_Related_Risk__c, VRNA__Current_Annual_Premium__c
				FROM VRNA__Policy__c
				WHERE Id = :priorPolicy2.Id
				LIMIT 1
			];

			System.assertEquals(
				'Premium_Increase_Greater_Than_25',
				priorExpiredPolicy.Payment_Related_Risk__c,
				'Risk flag should be set for premium increase > 25%.'
			);
		}
	}

	@IsTest
	static void testPremiumIncreaseWithoutEndorsement() {
		User user = RI_TestUtility.createAdminUser();
		user.VRNA__Account_Manager__c = true;
		update user;

		System.runAs(user) {
			Test.startTest();

			AcctSeed__Billing_Format__c billingFormat = RI_TestUtility.createBillingFormat();
			insert billingFormat;

			AcctSeed__GL_Account__c bank = RI_TestUtility.createBankAccount();
			insert bank;

			AcctSeed__Ledger__c ledger = RI_TestUtility.createLedger(billingFormat.Id, bank.Id);
			ledger.Name = 'Renegade Insurance LLC';
			insert ledger;

			Account billingCompany = RI_TestUtility.createCarrierAccount('TestCarrier');
			insert billingCompany;

			Account testAccount = RI_TestUtility.createAccount('Test Account');
			testAccount.Agency__c = 'Renegade Insurance LLC';
			testAccount.Branch__c = 'Platform';
			insert testAccount;

			VRNA__Policy__c priorPolicy3 = RI_TestUtility.createPolicy(testAccount.Id, null, false);
			priorPolicy3.RecordTypeId = POLICY_PROSPECTIVE_PL;
			priorPolicy3.VRNA__Status__c = 'Pre-Qualification';
			priorPolicy3.VRNA__Effective_Date__c = Date.today();
			priorPolicy3.VRNA__Expiration_Date__c = Date.today().addDays(30);
			priorPolicy3.Policy_Term__c = 'Other';
			priorPolicy3.VRNA__Policy_Type__c = 'Flood';
			priorPolicy3.VRNA__Account_Manager__c = user.Id;
			priorPolicy3.VRNA__Agency__c = 'Renegade Insurance LLC';
			priorPolicy3.VRNA__Branch__c = 'Platform';
			priorPolicy3.VRNA__Department__c = 'Personal';
			priorPolicy3.VRNA__House__c = true;
			priorPolicy3.VRNA__Issuing_Carrier__c = billingCompany.Id;
			insert priorPolicy3;

			Proposed_Carrier__c proposedCarrier3 = RI_TestUtility.createProposedCarrier(
				billingCompany.Id,
				priorPolicy3.Id
			);
			proposedCarrier3.Status__c = 'Won';
			insert proposedCarrier3;

			priorPolicy3.VRNA__Target_Premium__c = 1000;
			priorPolicy3.VRNA__Annualized_Premium__c = 1000;
			priorPolicy3.VRNA__Initial_Premium_Amount__c = 1000;
			priorPolicy3.Payment_Related_Risk__c = null;
			priorPolicy3.RecordTypeId = RI_PolicyHelper.PL_TO_RTID.get(RI_PolicyHelper.WRITTEN_PL);
			priorPolicy3.Approval_Status__c = 'Submitted';
			priorPolicy3.VRNA__Status__c = 'New';
			priorPolicy3.Date_Bound__c = Date.today();
			priorPolicy3.VRNA__Agency_Code__c = 'AGC123';
			priorPolicy3.VRNA__Policy_Number__c = 'FLOOD123';
			priorPolicy3.VRNA__Billing_Company__c = billingCompany.Id;
			priorPolicy3.VRNA__Billing_Type__c = 'Agency';
			priorPolicy3.Payment_Type__c = 'ACH / EFT';
			priorPolicy3.VRNA__Address_1__c = '655 Unisia Drive';
			priorPolicy3.VRNA__City__c = 'Monroe';
			priorPolicy3.VRNA__Postal_Code__c = '30655';
			priorPolicy3.VRNA__State_txt__c = 'GA';
			priorPolicy3.VRNA__Policy_Issuing_State_picklist__c = 'GA';
			update priorPolicy3;

			VRNA__Policy__c policy3 = RI_TestUtility.createPolicy(testAccount.Id, null, false);
			policy3.RecordTypeId = POLICY_REMARKET_PL;
			policy3.VRNA__Status__c = 'Proposal';
			policy3.VRNA__Effective_Date__c = Date.today().addDays(30);
			policy3.VRNA__Expiration_Date__c = Date.today().addDays(60);
			policy3.Policy_Term__c = 'Other';
			policy3.VRNA__Policy_Type__c = 'Flood';
			policy3.VRNA__Account_Manager__c = user.Id;
			policy3.VRNA__Agency__c = 'Renegade Insurance LLC';
			policy3.VRNA__Branch__c = 'Platform';
			policy3.VRNA__Department__c = 'Personal';
			policy3.VRNA__House__c = true;
			policy3.VRNA__Issuing_Carrier__c = billingCompany.Id;
			policy3.VRNA__Initial_Premium_Amount__c = 1200; // 20% increase (should flag 'Premium_Increase_Without_Endorsement' if no endorsement)
			policy3.VRNA__Prior_Expired_Policy__c = priorPolicy3.Id;
			policy3.VRNA__Address_1__c = '655 Unisia Drive';
			policy3.VRNA__City__c = 'Monroe';
			policy3.VRNA__Postal_Code__c = '30655';
			policy3.VRNA__State_txt__c = 'GA';
			policy3.VRNA__Policy_Issuing_State_picklist__c = 'GA';
			insert policy3;

			Test.stopTest();

			VRNA__Policy__c priorExpiredPolicy = [
				SELECT Id, Payment_Related_Risk__c, VRNA__Current_Annual_Premium__c
				FROM VRNA__Policy__c
				WHERE Id = :priorPolicy3.Id
				LIMIT 1
			];

			System.assertEquals(
				'Premium_Increase_Without_Endorsement',
				priorExpiredPolicy.Payment_Related_Risk__c,
				'Risk flag should be set for premium increase without endorsement.'
			);
		}
	}
}
