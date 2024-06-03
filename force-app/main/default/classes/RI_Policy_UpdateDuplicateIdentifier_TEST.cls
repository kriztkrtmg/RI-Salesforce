@isTest
public class RI_Policy_UpdateDuplicateIdentifier_TEST {
	@isTest
	public static void testUpdateDuplicateIdentifier() {
		Account account = RI_TestUtility.createAccount('Test Account');
		insert account;
		// Create test data
		VRNA__Policy__c policy = RI_TestUtility.createPolicy(account.Id, null, false);
		policy.VRNA__Expiration_Date__c = Date.today().addDays(10);
        policy.CCV_Policy__c = false;
        policy.VRNA__Policy_Number__c = 'TEST123';

		// Insert the test record
		insert policy;

        
		//1: Verify that Duplicate_Identifier__c is populated and matches with string combination of policy number and effective date
		policy = [
			SELECT Id, Duplicate_Identifier__c, VRNA__Policy_Number__c, VRNA__Effective_Date__c
			FROM VRNA__Policy__c
			WHERE Id = :policy.Id
		];
		System.assertEquals(
			policy.VRNA__Policy_Number__c + '_' + String.valueOf(policy.VRNA__Effective_Date__c),
			policy.Duplicate_Identifier__c,
			'Duplicate_Identifier__c should contain a string that combines the values of VRNA__Policy_Number__c and VRNA__Effective_Date__c with an underscore in between.'
		);

        
		//2: Verify that Duplicate_Identifier__c is updated after Effective Date Update
		Date newEffectiveDate = Date.today().addDays(7);
		policy.VRNA__Effective_Date__c = newEffectiveDate;
		update policy;
        
		policy = [
			SELECT Id, Duplicate_Identifier__c, VRNA__Policy_Number__c, VRNA__Effective_Date__c
			FROM VRNA__Policy__c
			WHERE Id = :policy.Id
		];
		System.assertEquals(
			policy.VRNA__Policy_Number__c + '_' + String.valueOf(policy.VRNA__Effective_Date__c),
			policy.Duplicate_Identifier__c,
			'Duplicate_Identifier__c should contain a string that combines the values of VRNA__Policy_Number__c and VRNA__Effective_Date__c with an underscore in between.'
		);

        
		//3: Verify that Duplicate_Identifier__c is null after updating VRNA__Effective_Date__c to null
		policy.VRNA__Effective_Date__c = null;
		update policy;
        
		policy = [
			SELECT Id, Duplicate_Identifier__c, VRNA__Policy_Number__c, VRNA__Effective_Date__c
			FROM VRNA__Policy__c
			WHERE Id = :policy.Id
		];
		System.assertEquals(null, policy.Duplicate_Identifier__c, 'Duplicate_Identifier__c should be null if VRNA__Effective_Date__c is null');

		
		//4: Verify that Duplicate_Identifier__c is null if policy is CCV
		policy.VRNA__Effective_Date__c = newEffectiveDate;
		policy.CCV_Policy__c = true;
		update policy;
        
		policy = [
			SELECT Id, Duplicate_Identifier__c, VRNA__Policy_Number__c, VRNA__Effective_Date__c
			FROM VRNA__Policy__c
			WHERE Id = :policy.Id
		];
		System.assertEquals(null, policy.Duplicate_Identifier__c, 'Duplicate_Identifier__c should be null if Policy is CCV');
        
        
        //5: Verify that Duplicate_Identifier__c is null if Policy Number is TBD
        policy.CCV_Policy__c = false;
        policy.VRNA__Policy_Number__c = 'TBD';
        update Policy;
        
        policy = [
			SELECT Id, Duplicate_Identifier__c, VRNA__Policy_Number__c, VRNA__Effective_Date__c
			FROM VRNA__Policy__c
			WHERE Id = :policy.Id
		];
		System.assertEquals(null, policy.Duplicate_Identifier__c, 'Duplicate_Identifier__c should be null if Policy Number is TBD');
        
        //6: Verify that Duplicate_Identifier__c is null if Policy Number is TBA
        policy.VRNA__Policy_Number__c = 'TBA';
        update Policy;
        
        policy = [
			SELECT Id, Duplicate_Identifier__c, VRNA__Policy_Number__c, VRNA__Effective_Date__c
			FROM VRNA__Policy__c
			WHERE Id = :policy.Id
		];
		System.assertEquals(null, policy.Duplicate_Identifier__c, 'Duplicate_Identifier__c should be null if Policy Number is TBA'); 
	}
}