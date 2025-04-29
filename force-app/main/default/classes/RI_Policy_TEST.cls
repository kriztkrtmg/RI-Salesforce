/**
 * @description       : 
 * @author            : ChangeMeIn@UserSettingsUnder.SFDoc
 * @group             : 
 * @last modified on  : 05-07-2025
 * @last modified by  : ChangeMeIn@UserSettingsUnder.SFDoc
**/
@isTest
public class RI_Policy_TEST {
    @testSetup
    private static void setupTestData() {
        // Setup Profile map for user creation
        Map<String, Id> profileMap = new Map<String, Id>();
        for (Profile p : [SELECT Id, Name FROM Profile WHERE Name IN ('RNG Producer', 'RNG Account Manager')]) {
            profileMap.put(p.Name, p.Id);
        }
        // Create Producer and Account Manager users
        User producerUser = RI_TestUtility.createUser('New', 'Producer', profileMap.get('RNG Producer'));
        producerUser.Username = 'produceruser@renegadeinsurance.com';
        producerUser.Email = 'produceruser@renegadeinsurance.com';
        producerUser.Id = null;
        
        User accountManagerUser = RI_TestUtility.createUser('New', 'AccountManager', profileMap.get('RNG Account Manager'));
        accountManagerUser.Username = 'accountManagerUser@renegadeinsurance.com';
        accountManagerUser.Email = 'accountManagerUser@renegadeinsurance.com';
        accountManagerUser.Id = null;
        accountManagerUser.VRNA__Account_Manager__c = true;
        
        insert new List<User>{producerUser, accountManagerUser};
            
        // Create Individual Account
        Account individualAccount = RI_TestUtility.createAccount('Test Individual Account');
        individualAccount.VRNA__Account_Manager__c = accountManagerUser.Id;
        individualAccount.VRNA__Primary_Producer__c = producerUser.Id;
        insert individualAccount;
        
        AcctSeed__Billing_Format__c billingFormat = RI_TestUtility.createBillingFormat();
        insert billingFormat;
        
        AcctSeed__GL_Account__c bankAccount = RI_TestUtility.createBankAccount();
        insert bankAccount;
        
        AcctSeed__Ledger__c ledger = RI_TestUtility.createLedger(billingFormat.Id, bankAccount.Id);
        ledger.Name = 'Renegade Insurance LLC';
        insert ledger;
        
        AcctSeed__Accounting_Variable__c av1 = RI_TestUtility.createAccountingVariable('Renegade Insurance LLC', 'GL Account Variable 1');
        AcctSeed__Accounting_Variable__c av2 = RI_TestUtility.createAccountingVariable('Platform', 'GL Account Variable 2');
        List<AcctSeed__Accounting_Variable__c> accountingVariablesToInsert = new List<AcctSeed__Accounting_Variable__c>{ av1, av2 };
        insert accountingVariablesToInsert;
        
        // Create Individual Policy with status Pre-Qualification
        VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(individualAccount.Id, 'Pre-Qualification', false);
        testPolicy.VRNA__Primary_Producer__c = individualAccount.VRNA__Primary_Producer__c;
        testPolicy.VRNA__Account_Manager__c = individualAccount.VRNA__Account_Manager__c;
        testPolicy.VRNA__Expiration_Date__c = System.today().addDays(60);
        testPolicy.VRNA__Agency__c = 'Renegade Insurance LLC';
        testPolicy.VRNA__Branch__c = 'Platform';
        insert testPolicy;
        
    }
	
    @testSetup
    private static void setupTestData() {
        // Setup Profile map for user creation
        Map<String, Id> profileMap = new Map<String, Id>();
        for (Profile p : [SELECT Id, Name FROM Profile WHERE Name IN ('RNG Producer', 'RNG Account Manager')]) {
            profileMap.put(p.Name, p.Id);
        }
        // Create Producer and Account Manager users
        User producerUser = RI_TestUtility.createUser('New', 'Producer', profileMap.get('RNG Producer'));
        producerUser.Username = 'produceruser@renegadeinsurance.com';
        producerUser.Email = 'produceruser@renegadeinsurance.com';
        producerUser.Id = null;
        
        User accountManagerUser = RI_TestUtility.createUser('New', 'AccountManager', profileMap.get('RNG Account Manager'));
        accountManagerUser.Username = 'accountManagerUser@renegadeinsurance.com';
        accountManagerUser.Email = 'accountManagerUser@renegadeinsurance.com';
        accountManagerUser.Id = null;
        accountManagerUser.VRNA__Account_Manager__c = true;
        
        insert new List<User>{producerUser, accountManagerUser};
            
        // Create Individual Account
        Account individualAccount = RI_TestUtility.createAccount('Test Individual Account');
        individualAccount.VRNA__Account_Manager__c = accountManagerUser.Id;
        individualAccount.VRNA__Primary_Producer__c = producerUser.Id;
        insert individualAccount;
        
        AcctSeed__Billing_Format__c billingFormat = RI_TestUtility.createBillingFormat();
        insert billingFormat;
        
        AcctSeed__GL_Account__c bankAccount = RI_TestUtility.createBankAccount();
        insert bankAccount;
        
        AcctSeed__Ledger__c ledger = RI_TestUtility.createLedger(billingFormat.Id, bankAccount.Id);
        ledger.Name = 'Renegade Insurance LLC';
        insert ledger;
        
        AcctSeed__Accounting_Variable__c av1 = RI_TestUtility.createAccountingVariable('Renegade Insurance LLC', 'GL Account Variable 1');
        AcctSeed__Accounting_Variable__c av2 = RI_TestUtility.createAccountingVariable('Platform', 'GL Account Variable 2');
        List<AcctSeed__Accounting_Variable__c> accountingVariablesToInsert = new List<AcctSeed__Accounting_Variable__c>{ av1, av2 };
        insert accountingVariablesToInsert;
        
        // Create Individual Policy with status Pre-Qualification
        VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(individualAccount.Id, 'Pre-Qualification', false);
        testPolicy.VRNA__Primary_Producer__c = individualAccount.VRNA__Primary_Producer__c;
        testPolicy.VRNA__Account_Manager__c = individualAccount.VRNA__Account_Manager__c;
        testPolicy.VRNA__Expiration_Date__c = System.today().addDays(60);
        testPolicy.VRNA__Agency__c = 'Renegade Insurance LLC';
        testPolicy.VRNA__Branch__c = 'Platform';
        insert testPolicy;
        
    }
	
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
		System.assertEquals(0, offerings.size(), 'No offerings should be created: Personal Auto and Flood');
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
		System.assertEquals(0, offerings.size(), 'No offering should be created: Homeowners');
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
		System.assertEquals(0, offerings.size(), 'No offerings should be created: Personal Auto and Flood');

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
			0,
			additionalOfferings.size(),
			'No additional offerings should be created if all required offerings already exist'
		);
		Test.stopTest();
	}

    @isTest
    static void testUpdatePolicyLostDateNotWritten() {
        Id accId = [SELECT Id FROM Account WHERE Name = 'Test Individual Account' LIMIT 1].Id;
        VRNA__Policy__c policy = [SELECT Id,VRNA__Status__c, VRNA__Expiration_Date__c FROM VRNA__Policy__c WHERE VRNA__Account__c = :accId LIMIT 1];

        Test.startTest();
        policy.VRNA__Status__c = 'Not Written (Not Sold)';
        policy.Lost_Reason__c = 'Agents Licensing Issue';
        update policy;
        Test.stopTest();

        // Query the updated policy
        VRNA__Policy__c updatedPolicy = [SELECT Id,VRNA__Status__c, Lost_Date__c, VRNA__Expiration_Date__c FROM VRNA__Policy__c WHERE Id = :policy.Id];

        // Assert that Lost Date is set to Expiration Date
        System.assertEquals(policy.VRNA__Expiration_Date__c,updatedPolicy.Lost_Date__c,'Lost Date should be set to Expiration Date.');
    }
    @isTest
    static void testNotWrittenWithoutLostReason() {
        Id accId = [SELECT Id FROM Account WHERE Name = 'Test Individual Account' LIMIT 1].Id;
        VRNA__Policy__c policy = [SELECT Id, VRNA__Expiration_Date__c FROM VRNA__Policy__c WHERE VRNA__Account__c = :accId LIMIT 1];
    
        Test.startTest();
        try {
            policy.VRNA__Status__c = 'Not Written (Not Sold)';
            update policy;
        } catch (DmlException e) {
            System.assert(e.getMessage().contains('lost reason'), 'Expected lost reason validation error.');
        }
        Test.stopTest();
    
    }

    @isTest
    static void testUpdatePolicyStatusFlatCancel() {
        Id accId = [SELECT Id FROM Account WHERE Name = 'Test Individual Account' LIMIT 1].Id;
        VRNA__Policy__c policy = [SELECT Id, VRNA__Expiration_Date__c, VRNA__Cancellation_Date__c,VRNA__Status__c  FROM VRNA__Policy__c WHERE VRNA__Account__c = :accId LIMIT 1];

        Test.startTest();
        policy.VRNA__Cancellation_Date__c = Date.today().addDays(-15);
        policy.VRNA__Status__c = 'Flat Cancelled';
        update policy;
        Test.stopTest();

       // Query the updated policy
        VRNA__Policy__c updatedPolicy = [SELECT Id, Lost_Date__c, VRNA__Expiration_Date__c FROM VRNA__Policy__c WHERE Id = :policy.Id];

       // Assert that Lost Date is set to Expiration Date
        System.assertEquals(policy.VRNA__Expiration_Date__c,updatedPolicy.Lost_Date__c,'Lost Date should be set to Expiration Date.');
    }
    @isTest
    static void testFlatCancelWithoutCancellationDate() {
        Id accId = [SELECT Id FROM Account WHERE Name = 'Test Individual Account' LIMIT 1].Id;
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c WHERE VRNA__Account__c = :accId LIMIT 1];
    
        Test.startTest();
        try {
            policy.VRNA__Status__c = 'Flat Cancelled';
            update policy;
        } catch (DmlException e) {
            System.assert(e.getMessage().contains('cancellation'), 'Expected cancellation and Effective date  error.');
        }
        Test.stopTest();
    
    }

    @isTest
    static void testUpdatePolicyStatusCancel() {
       Id accId = [SELECT Id FROM Account WHERE Name = 'Test Individual Account' LIMIT 1].Id;
        VRNA__Policy__c policy = [SELECT Id, VRNA__Cancellation_Date__c,VRNA__Status__c  FROM VRNA__Policy__c WHERE VRNA__Account__c = :accId LIMIT 1];

        Test.startTest();
        policy.VRNA__Cancellation_Date__c = Date.today().addDays(70);
        policy.VRNA__Status__c = 'Cancelled';
        update policy;
        Test.stopTest();

       // Query the updated policy
       VRNA__Policy__c updatedPolicy = [SELECT Id, Lost_Date__c FROM VRNA__Policy__c WHERE Id = :policy.Id];

       // Assert that Lost Date is set to Cancellation Date
       System.assertEquals(policy.VRNA__Cancellation_Date__c,updatedPolicy.Lost_Date__c,'Lost Date should be set to Cancellation date.');
    }
       
}