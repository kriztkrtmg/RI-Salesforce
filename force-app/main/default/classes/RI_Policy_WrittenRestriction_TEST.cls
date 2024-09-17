@isTest
public class RI_Policy_WrittenRestriction_TEST {
	@isTest
	public static void testPolicyWrittenRestriction() {
		String billingMessage = RI_Policy_WrittenRestriction.billingMessage;
        String taskMessage = RI_Policy_WrittenRestriction.taskMessage;
		Account account = RI_TestUtility.createAccount('Test Account');
		Account carrierAccount = RI_TestUtility.createCarrierAccount('Carrier Account');
		List<Account> accountsToInsert = new List<Account>{ account, carrierAccount };
		insert accountsToInsert;

		VRNA__Policy__c policy = RI_TestUtility.createWrittenPolicy(account.Id, false);
		policy.VRNA__House__c = true;
		policy.VRNA__Expiration_Date__c = Date.today().addDays(10);
		policy.Offered_300K_Personal_Liability_limit__c = 'Yes';
		policy.VRNA__Billing_Company__c = carrierAccount.Id;
		policy.VRNA__Policy_Number__c = 'TEST123';
		policy.Initial_Amount_Collected__c = 100;
		policy.VRNA__Agency_Code__c = '123123';
		policy.Payment_Type__c = 'Cash';
		policy.Pay_Mode__c = 'Manual';
		policy.VRNA__Agency__c = null;
		policy.VRNA__Branch__c = null;
		policy.VRNA__Billing_Frequency__c = 'Annual';
		policy.VRNA__Billing_Type__c = 'Agency';
		policy.VRNA__Status__c = 'Pending';
		insert policy;

		Proposed_Carrier__c proposedCarrier = RI_TestUtility.createProposedCarrier(carrierAccount.Id, policy.Id);
		proposedCarrier.Status__c = 'Won';
		insert proposedCarrier;

		/* 1: Verification of blocking policy status updates to "Written (Sold)"" stage if
         	there is no Billing record.
         */
		try {
			policy.VRNA__Status__c = 'Written (Sold)';
			update policy;
			Assert.fail('The policy update did not throw an exception as expected.');
		} catch (Exception e) {
			Assert.isTrue(
				e.getMessage().contains(billingMessage),
				'The exception message does not contain the expected validation error message.'
			);
		}

		policy = [
			SELECT Id, VRNA__Status__c
			FROM VRNA__Policy__c
			WHERE Id = :policy.Id
		];

		System.assertEquals(
			'Pending',
			policy.VRNA__Status__c,
			'Policy status should be Pending because update failed by validation.'
		);

		/* 2: Verification of blocking policy status updates to "Written (Sold)"" stage if
         	there is Billing record but not Payment_Collection_Pending task.
         */
		AcctSeed__Accounting_Period__c accountingPeriod = RI_TestUtility.createAccountingPeriod();
		insert accountingPeriod;

		AcctSeed__Billing_Format__c billingFormat = RI_TestUtility.createBillingFormat();
		insert billingFormat;

		AcctSeed__GL_Account__c bankAccount = RI_TestUtility.createBankAccount();
		insert bankAccount;

		AcctSeed__Ledger__c ledger = RI_TestUtility.createLedger(billingFormat.Id, bankAccount.Id);
		insert ledger;

		// Create billing for policy
		AcctSeed__Billing__c billing = RI_TestUtility.createBilling(
			account.Id,
			policy.Id,
			accountingPeriod.Id,
			billingFormat.Id,
			ledger.Id
		);
		insert billing;

		try {
			policy.VRNA__Status__c = 'Written (Sold)';
			update policy;
			Assert.fail('The policy update did not throw an exception as expected.');
		} catch (Exception e) {
			Assert.isTrue(
				e.getMessage().contains(taskMessage),
				'The exception message does not contain the expected validation error message.'
			);
		}

		policy = [
			SELECT Id, VRNA__Status__c
			FROM VRNA__Policy__c
			WHERE Id = :policy.Id
		];

		System.assertEquals(
			'Pending',
			policy.VRNA__Status__c,
			'Policy status should be Pending because there is no Payment_Collection_Pending task even though there is billing record.'
		);

		/* 3: Verification of blocking policy status updates to "Written (Sold)"" stage if
         	there is Billing record but Payment_Collection_Pending task is not completed.
         */

		//Create Payment_Collection_Pending task
		Task pcpTask = RI_TestUtility.createPCPTask(policy.Id);
		insert pcpTask;

		try {
			policy.VRNA__Status__c = 'Written (Sold)';
			update policy;
			Assert.fail('The policy update did not throw an exception as expected.');
		} catch (Exception e) {
			Assert.isTrue(
				e.getMessage().contains(taskMessage),
				'The exception message does not contain the expected validation error message.'
			);
		}

		policy = [
			SELECT Id, VRNA__Status__c
			FROM VRNA__Policy__c
			WHERE Id = :policy.Id
		];

		System.assertEquals(
			'Pending',
			policy.VRNA__Status__c,
			'Policy status should be Pending because there is incomplete Payment_Collection_Pending task.'
		);

		/* 4: Verification of allow policy status updates to "Written (Sold)"" stage if
         	there is Billing record and Closed Payment_Collection_Pending task.
         */

		pcpTask.Status = 'Completed';
		update pcpTask;
		policy.VRNA__Status__c = 'Written (Sold)';
		update policy;

		policy = [
			SELECT Id, VRNA__Status__c
			FROM VRNA__Policy__c
			WHERE Id = :policy.Id
		];

		System.assertEquals(
			'Written (Sold)',
			policy.VRNA__Status__c,
			'Policy status should be Written (Sold) because there is billing record and Closed Payment_Collection_Pending task.'
		);
	}
}