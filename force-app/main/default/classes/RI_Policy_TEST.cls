@isTest
public class RI_Policy_TEST {
	@isTest
	static void testCreateOfferingsHomeownersPolicy() {
		Test.startTest();
		Account acc = RI_TestUtility.createAccount('Account One');
		acc.VRNA__Email__c = 'accountone@example.com';
		acc.Phone = '9679672345';
		insert acc;

		// Insert a Homeowners policy for Account 2
		VRNA__Policy__c newPolicy = RI_TestUtility.createPolicy(acc.Id, null, false);
		newPolicy.VRNA__Policy_Type__c = 'Homeowners';
		insert newPolicy;

		// Verify offerings are created correctly
		List<Product_Offering__c> offerings = [
			SELECT Policy_Type__c
			FROM Product_Offering__c
			WHERE Master_Account__c = :acc.Id
		];
		System.assertEquals(2, offerings.size(), 'Two offerings should be created: Personal Auto and Flood');
		Test.stopTest();
	}

	@isTest
	static void testCreateOfferingsPersonalAutoPolicy() {
		Test.startTest();
		Account acc = RI_TestUtility.createAccount('Account Two');
		acc.VRNA__Email__c = 'accounttwo@example.com';
		acc.Phone = '9219217890';
		insert acc;

		VRNA__Policy__c newPolicy = RI_TestUtility.createPolicy(acc.Id, null, false);
		newPolicy.VRNA__Policy_Type__c = 'Personal Auto';
		insert newPolicy;

		// Verify offerings are created correctly
		List<Product_Offering__c> offerings = [
			SELECT Policy_Type__c
			FROM Product_Offering__c
			WHERE Master_Account__c = :acc.Id
		];
		System.assertEquals(1, offerings.size(), 'One offering should be created: Homeowners');
		Test.stopTest();
	}

	@isTest
	static void testNoOfferingsCreatedForEmptyPolicyList() {
		Test.startTest();
		// Prepare an empty list of policies
		List<VRNA__Policy__c> emptyPolicyList = new List<VRNA__Policy__c>();
		insert emptyPolicyList;

		// Verify no offerings are created
		List<Product_Offering__c> offerings = [SELECT Id FROM Product_Offering__c];
		System.assertEquals(0, offerings.size(), 'No offerings should be created when the policy list is empty');
		Test.stopTest();
	}

	@isTest
	static void testNoOfferingsCreatedForUnsupportedPolicyType() {
		Test.startTest();
		// Create a test account
		Account acc = RI_TestUtility.createAccount('Account Four');
		acc.VRNA__Email__c = 'accountfour@example.com';
		acc.Phone = '9119111234';
		insert acc;

		// Insert a policy with an unsupported type
		VRNA__Policy__c unsupportedPolicy = RI_TestUtility.createPolicy(acc.Id, null, false);
		unsupportedPolicy.VRNA__Policy_Type__c = 'Accident';
		insert unsupportedPolicy;

		// Verify no offerings are created
		List<Product_Offering__c> offerings = [SELECT Id FROM Product_Offering__c WHERE Master_Account__c = :acc.Id];
		System.assertEquals(0, offerings.size(), 'No offerings should be created for unsupported policy types');
		Test.stopTest();
	}

	@isTest
	static void testNoOfferingsCreatedIfAllExist() {
		Test.startTest();
		// Create a test account
		Account acc = RI_TestUtility.createAccount('Account Six');
		acc.VRNA__Email__c = 'accountsix@example.com';
		acc.Phone = '9149146789';
		insert acc;

		// Insert a Homeowners policy for the account
		VRNA__Policy__c homeownersPolicy = RI_TestUtility.createPolicy(acc.Id, null, false);
		homeownersPolicy.VRNA__Policy_Type__c = 'Homeowners';
		insert homeownersPolicy;

		// Verify offerings are created correctly
		List<Product_Offering__c> offerings = [
			SELECT Policy_Type__c
			FROM Product_Offering__c
			WHERE Master_Account__c = :acc.Id
		];
		System.assertEquals(2, offerings.size(), 'Two offerings should be created: Personal Auto and Flood');

		VRNA__Policy__c newHomeownersPolicy = RI_TestUtility.createPolicy(acc.Id, null, false);
		newHomeownersPolicy.VRNA__Policy_Type__c = 'Homeowners';
		insert newHomeownersPolicy;

		// Verify no additional offerings are created
		List<Product_Offering__c> additionalOfferings = [
			SELECT Policy_Type__c
			FROM Product_Offering__c
			WHERE Master_Account__c = :acc.Id
		];
		System.assertEquals(
			2,
			additionalOfferings.size(),
			'No additional offerings should be created if all required offerings already exist'
		);
		Test.stopTest();
	}
}
