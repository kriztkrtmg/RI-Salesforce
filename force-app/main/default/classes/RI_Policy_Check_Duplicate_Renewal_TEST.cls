@isTest
private class RI_Policy_Check_Duplicate_Renewal_TEST {
	@isTest
	static void testWithSupersededPolicy() {
		// Setup test data
		Account testAccount = RI_TestUtility.createAccount('test account');
		insert testAccount;

		VRNA__Policy__c testPolicy1 = RI_TestUtility.createPolicy(testAccount.Id, null, false);
		insert testPolicy1;

		VRNA__Policy__c testPolicy2 = RI_TestUtility.createPolicy(testAccount.Id, null, false);
		insert testPolicy2;

		testPolicy1.VRNA__Superseded_By__c = testPolicy2.Id;
		update testPolicy1;

		// Execute the method under test
		Test.startTest();
		String result = RI_Policy_Check_Duplicate_Renewal.checkPolicyAndRedirect(testPolicy1.Id);
		Test.stopTest();

		// Verify the result
		System.assertNotEquals(null, result, 'The method should return the deep link URL for the superseded policy.');
	}

	@isTest
	static void testWithoutSupersededPolicy() {
		// Setup test data
		Account testAccount = RI_TestUtility.createAccount('test account');
		insert testAccount;
        
        VRNA__Policy__c policy = new VRNA__Policy__c();
        policy.VRNA__Account__c = testAccount.Id;
        policy.VRNA__Policy_Type__c = 'Homeowners';
		insert policy;

		// Execute the method under test
		Test.startTest();
		String result = RI_Policy_Check_Duplicate_Renewal.checkPolicyAndRedirect(policy.Id);
		Test.stopTest();

		// Verify the result
		System.assertEquals(null, result, 'The method should indicate no superseded value was found.');
	}
}