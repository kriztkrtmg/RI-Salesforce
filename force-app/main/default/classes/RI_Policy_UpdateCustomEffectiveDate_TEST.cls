@isTest
public class RI_Policy_UpdateCustomEffectiveDate_TEST {
	@isTest
	public static void testCustomEffectiveDateUpdate() {
		Account account = RI_TestUtility.createAccount('Test Account');
		insert account;
		// Create test data
		VRNA__Policy__c policy = RI_TestUtility.createPolicy(account.Id, null, false);
		policy.VRNA__Expiration_Date__c = Date.today().addDays(10);

		// Insert the test record
		insert policy;

		//1: Verify that Custom Effective Date is populated and matches with Effective Date after insert
		policy = [
			SELECT Id, VRNA__Effective_Date__c, Custom_Effective_Date__c
			FROM VRNA__Policy__c
			WHERE Id = :policy.Id
		];
		System.assertEquals(
			String.valueOf(policy.VRNA__Effective_Date__c),
			policy.Custom_Effective_Date__c,
			'Custom Effective Date should match Effective Date'
		);

		// Update the Effective Date
		Date newEffectiveDate = Date.today().addDays(7);
		policy.VRNA__Effective_Date__c = newEffectiveDate;
		update policy;

		//2: Verify that Custom Effective Date is updated after update
		policy = [
			SELECT Id, VRNA__Effective_Date__c, Custom_Effective_Date__c
			FROM VRNA__Policy__c
			WHERE Id = :policy.Id
		];
		System.assertEquals(
			String.valueOf(newEffectiveDate),
			policy.Custom_Effective_Date__c,
			'Custom Effective Date should match Effective Date'
		);

		// Update the Effective Date to null
		policy.VRNA__Effective_Date__c = null;
		update policy;

		//3: Verify that Custom Effective Date is null after updating VRNA__Effective_Date__c to null
		policy = [
			SELECT Id, VRNA__Effective_Date__c, Custom_Effective_Date__c
			FROM VRNA__Policy__c
			WHERE Id = :policy.Id
		];
		System.assertEquals(null, policy.Custom_Effective_Date__c, 'Custom Effective Date should be null');

		// Update the Custom Effective Date to null
		policy.VRNA__Effective_Date__c = newEffectiveDate;
		policy.Custom_Effective_Date__c = null;
		update policy;

		//4: Verify that Custom Effective Date is updated if it is null but VRNA__Effective_Date__c is not null
		policy = [
			SELECT Id, VRNA__Effective_Date__c, Custom_Effective_Date__c
			FROM VRNA__Policy__c
			WHERE Id = :policy.Id
		];
		System.assertEquals(
			String.valueOf(newEffectiveDate),
			policy.Custom_Effective_Date__c,
			'Custom Effective Date should match Effective Date and is should not be null'
		);
	}
}