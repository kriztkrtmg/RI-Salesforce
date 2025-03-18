/**
 * @description Test class for RI_InsurancePolicyCategorization
 */
@isTest
public class RI_PolicyLimitCategorization_TEST {
	@isTest
	static void testDetermineAutoCategory_Standard() {
		// Test standard category
		String category = RI_PolicyLimitCategorization.determineAutoCategory(75000, 150000, 75000);
		System.assertEquals(
			RI_PolicyLimitCategorization.CATEGORY_STANDARD,
			category,
			'Should be categorized as Standard'
		);
	}

	@isTest
	static void testDetermineAutoCategory_Preferred() {
		// Test preferred category
		String category = RI_PolicyLimitCategorization.determineAutoCategory(150000, 300000, 150000);
		System.assertEquals(
			RI_PolicyLimitCategorization.CATEGORY_PREFERRED,
			category,
			'Should be categorized as Preferred'
		);
	}

	@isTest
	static void testDetermineAutoCategory_NonStandard() {
		// Test non-standard category
		String category = RI_PolicyLimitCategorization.determineAutoCategory(25000, 50000, 25000);
		System.assertEquals(
			RI_PolicyLimitCategorization.CATEGORY_NON_STANDARD,
			category,
			'Should be categorized as Non-Standard'
		);
	}

	@isTest
	static void testDetermineAutoCategory_NullValues() {
		// Test with null values
		String category = RI_PolicyLimitCategorization.determineAutoCategory(null, 150000, 75000);
		System.assertEquals(null, category, 'Should return null when any parameter is null');

		category = RI_PolicyLimitCategorization.determineAutoCategory(75000, null, 75000);
		System.assertEquals(null, category, 'Should return null when any parameter is null');

		category = RI_PolicyLimitCategorization.determineAutoCategory(75000, 150000, null);
		System.assertEquals(null, category, 'Should return null when any parameter is null');
	}

	@isTest
	static void testCategorizeAutoPolicies() {
		// Create test accounts
		Account testAccount = new Account(Name = 'Test Customer Account');
		insert testAccount;

		// Create Auto Policies with different dates
		VRNA__Policy__c autoPolicy1 = RI_TestUtility.createPolicy(testAccount.Id, null, false);
		autoPolicy1.VRNA__Policy_Type__c = 'Personal Auto';
		autoPolicy1.VRNA__Date_First_Written__c = Date.today().addDays(-10); // Older than threshold

		VRNA__Policy__c autoPolicy2 = RI_TestUtility.createPolicy(testAccount.Id, null, false);
		autoPolicy2.VRNA__Policy_Type__c = 'Personal Auto';
		autoPolicy2.VRNA__Date_First_Written__c = Date.today().addDays(-3); // Newer than threshold

		VRNA__Policy__c autoPolicy3 = RI_TestUtility.createPolicy(testAccount.Id, null, false);
		autoPolicy3.VRNA__Policy_Type__c = 'Personal Auto';
		autoPolicy3.VRNA__Date_First_Written__c = Date.today().addDays(-10); // Older than threshold

		List<VRNA__Policy__c> policies = new List<VRNA__Policy__c>{ autoPolicy1, autoPolicy2, autoPolicy3 };
		insert policies;

		// Create coverage options for auto policies
		VRNA__PL_Coverage_Options__c autoCoverage1 = new VRNA__PL_Coverage_Options__c(
			VRNA__Policy__c = autoPolicy1.Id,
			VRNA__Bodily_Injury_Liability_Each_Person__c = 75000, // Standard
			VRNA__Bodily_Injury_Liability_Each_Accident__c = 150000, // Standard
			VRNA__Property_Damage_Liability__c = 75000 // Standard
		);

		VRNA__PL_Coverage_Options__c autoCoverage2 = new VRNA__PL_Coverage_Options__c(
			VRNA__Policy__c = autoPolicy2.Id,
			VRNA__Bodily_Injury_Liability_Each_Person__c = 150000, // Preferred
			VRNA__Bodily_Injury_Liability_Each_Accident__c = 300000, // Preferred
			VRNA__Property_Damage_Liability__c = 150000 // Preferred
		);

		VRNA__PL_Coverage_Options__c autoCoverage3 = new VRNA__PL_Coverage_Options__c(
			VRNA__Policy__c = autoPolicy3.Id,
			VRNA__Bodily_Injury_Liability_Each_Person__c = 25000, // Non-Standard
			VRNA__Bodily_Injury_Liability_Each_Accident__c = 50000, // Non-Standard
			VRNA__Property_Damage_Liability__c = 25000 // Non-Standard
		);

		List<VRNA__PL_Coverage_Options__c> coverages = new List<VRNA__PL_Coverage_Options__c>{
			autoCoverage1,
			autoCoverage2,
			autoCoverage3
		};
		insert coverages;
		Test.startTest();

		// Get auto policies
		List<VRNA__Policy__c> autoPolicies = [
			SELECT Id, VRNA__Policy_Type__c, VRNA__Date_First_Written__c, Limit_Category__c
			FROM VRNA__Policy__c
			WHERE VRNA__Policy_Type__c = 'Personal Auto'
		];

		// Run categorization
		RI_PolicyLimitCategorization.categorizeAutoPolicies(autoPolicies);
		Test.stopTest();

		// Verify results
		List<VRNA__Policy__c> updatedPolicies = [
			SELECT Id, Name, Limit_Category__c, VRNA__Date_First_Written__c, VRNA__Effective_Date__c
			FROM VRNA__Policy__c
			WHERE VRNA__Policy_Type__c = 'Personal Auto'
		];

		VRNA__Policy__c standardPolicy = [
			SELECT Id, Limit_Category__c
			FROM VRNA__Policy__c
			WHERE
				Id IN (
					SELECT VRNA__Policy__c
					FROM VRNA__PL_Coverage_Options__c
					WHERE VRNA__Bodily_Injury_Liability_Each_Person__c = 75000 AND VRNA__Policy__c IN :updatedPolicies
				)
		];

		VRNA__Policy__c preferredPolicy = [
			SELECT Id, Limit_Category__c
			FROM VRNA__Policy__c
			WHERE
				Id IN (
					SELECT VRNA__Policy__c
					FROM VRNA__PL_Coverage_Options__c
					WHERE VRNA__Bodily_Injury_Liability_Each_Person__c = 150000 AND VRNA__Policy__c IN :updatedPolicies
				)
		];

		VRNA__Policy__c nonStandardPolicy = [
			SELECT Id, Limit_Category__c
			FROM VRNA__Policy__c
			WHERE
				Id IN (
					SELECT VRNA__Policy__c
					FROM VRNA__PL_Coverage_Options__c
					WHERE VRNA__Bodily_Injury_Liability_Each_Person__c = 25000 AND VRNA__Policy__c IN :updatedPolicies
				)
		];

		System.assertEquals(
			RI_PolicyLimitCategorization.CATEGORY_STANDARD,
			standardPolicy.Limit_Category__c,
			'Policy with 75K/150K/75K coverage should be Standard'
		);

		System.assertEquals(
			RI_PolicyLimitCategorization.CATEGORY_PREFERRED,
			preferredPolicy.Limit_Category__c,
			'Policy with 150K/300K/150K coverage should be Preferred'
		);

		System.assertEquals(
			RI_PolicyLimitCategorization.CATEGORY_NON_STANDARD,
			nonStandardPolicy.Limit_Category__c,
			'Policy with 25K/50K/25K coverage should be Non-Standard'
		);
	}

	@isTest
	static void testCategorizeHomePolicies() {
		// Create test accounts
		Account testAccount = new Account(Name = 'Test Customer Account');
		insert testAccount;
		// Create Home Policies
		VRNA__Policy__c homePolicy1 = RI_TestUtility.createPolicy(testAccount.Id, null, false);
		homePolicy1.VRNA__Policy_Type__c = 'Homeowners';
		homePolicy1.VRNA__Date_First_Written__c = Date.today().addDays(-10); // Older than threshold

		VRNA__Policy__c homePolicy2 = RI_TestUtility.createPolicy(testAccount.Id, null, false);
		homePolicy2.VRNA__Policy_Type__c = 'Homeowners';
		homePolicy2.VRNA__Date_First_Written__c = Date.today().addDays(-3); // Newer than threshold

		List<VRNA__Policy__c> policies = new List<VRNA__Policy__c>{ homePolicy1, homePolicy2 };
		insert policies;

		// Create coverage options for home policies
		VRNA__PL_Coverage_Options__c homeCoverage1 = new VRNA__PL_Coverage_Options__c(
			VRNA__Policy__c = homePolicy1.Id,
			VRNA__Dwelling_LimitAmount__c = 500000 // Regular
		);

		VRNA__PL_Coverage_Options__c homeCoverage2 = new VRNA__PL_Coverage_Options__c(
			VRNA__Policy__c = homePolicy2.Id,
			VRNA__Dwelling_LimitAmount__c = 1200000 // High Net Worth
		);

		List<VRNA__PL_Coverage_Options__c> coverages = new List<VRNA__PL_Coverage_Options__c>{
			homeCoverage1,
			homeCoverage2
		};
		insert coverages;

		Test.startTest();

		// Get home policies
		List<VRNA__Policy__c> homePolicies = [
			SELECT Id, VRNA__Policy_Type__c, VRNA__Date_First_Written__c
			FROM VRNA__Policy__c
			WHERE VRNA__Policy_Type__c = 'Homeowners'
		];

		// Run categorization
		RI_PolicyLimitCategorization.categorizeHomePolicies(homePolicies);

		Test.stopTest();

		// Verify results
		List<VRNA__Policy__c> updatedPolicies = [
			SELECT Id, Name, Limit_Category__c
			FROM VRNA__Policy__c
			WHERE VRNA__Policy_Type__c = 'Homeowners'
		];

		VRNA__Policy__c regularPolicy = [
			SELECT Id, Limit_Category__c
			FROM VRNA__Policy__c
			WHERE
				Id IN (
					SELECT VRNA__Policy__c
					FROM VRNA__PL_Coverage_Options__c
					WHERE VRNA__Dwelling_LimitAmount__c = 500000 AND VRNA__Policy__c IN :updatedPolicies
				)
		];

		VRNA__Policy__c highNetWorthPolicy = [
			SELECT Id, Limit_Category__c
			FROM VRNA__Policy__c
			WHERE
				Id IN (
					SELECT VRNA__Policy__c
					FROM VRNA__PL_Coverage_Options__c
					WHERE VRNA__Dwelling_LimitAmount__c = 1200000 AND VRNA__Policy__c IN :updatedPolicies
				)
		];

		System.assertNotEquals(
			RI_PolicyLimitCategorization.CATEGORY_HIGH_NET_WORTH,
			regularPolicy.Limit_Category__c,
			'Policy with 500K dwelling limit should not be High Net Worth'
		);

		System.assertEquals(
			RI_PolicyLimitCategorization.CATEGORY_HIGH_NET_WORTH,
			highNetWorthPolicy.Limit_Category__c,
			'Policy with 1.2M dwelling limit should be High Net Worth'
		);
	}

	@isTest
	static void testBatchExecution() {
		// Create test accounts
		Account testAccount = new Account(Name = 'Test Customer Account');
		insert testAccount;

		// Create Auto Policies with different dates
		VRNA__Policy__c autoPolicy = RI_TestUtility.createPolicy(testAccount.Id, null, false);
		autoPolicy.VRNA__Policy_Type__c = 'Personal Auto';
		autoPolicy.VRNA__Date_First_Written__c = Date.today().addDays(-10);

		insert autoPolicy;

		// Create coverage options for auto policies
		VRNA__PL_Coverage_Options__c autoCoverage = new VRNA__PL_Coverage_Options__c(
			VRNA__Policy__c = autoPolicy.Id,
			VRNA__Bodily_Injury_Liability_Each_Person__c = 75000, // Standard
			VRNA__Bodily_Injury_Liability_Each_Accident__c = 150000, // Standard
			VRNA__Property_Damage_Liability__c = 75000 // Standard
		);

		insert autoCoverage;

		// Create Home Policies
		VRNA__Policy__c homePolicy = RI_TestUtility.createPolicy(testAccount.Id, null, false);
		homePolicy.VRNA__Policy_Type__c = 'Homeowners';
		homePolicy.VRNA__Date_First_Written__c = Date.today().addDays(-10);

		insert homePolicy;

		// Create coverage options for home policy

		VRNA__PL_Coverage_Options__c homeCoverage = new VRNA__PL_Coverage_Options__c(
			VRNA__Policy__c = homePolicy.Id,
			VRNA__Dwelling_LimitAmount__c = 1200000 // High Net Worth
		);

		insert homeCoverage;

		Test.startTest();

		// Execute the batch for Personal Auto policies
		RI_PolicyLimitCategorizationBatch scheduler1 = new RI_PolicyLimitCategorizationBatch('Personal Auto');
		scheduler1.execute(null);

		// Execute the batch for Homeowners policies
		RI_PolicyLimitCategorizationBatch scheduler2 = new RI_PolicyLimitCategorizationBatch('Homeowners');
		scheduler2.execute(null);

		Test.stopTest();

		// Verify that the batch categorization has been applied
		List<VRNA__Policy__c> updatedAutoPolicies = [
			SELECT Id, Limit_Category__c
			FROM VRNA__Policy__c
			WHERE VRNA__Policy_Type__c = 'Personal Auto'
		];

		List<VRNA__Policy__c> updatedHomePolicies = [
			SELECT Id, Limit_Category__c
			FROM VRNA__Policy__c
			WHERE VRNA__Policy_Type__c = 'Homeowners'
		];

		// Assert that Personal Auto policies have been categorized
		for (VRNA__Policy__c policy : updatedAutoPolicies) {
			System.assertNotEquals(null, policy.Limit_Category__c, 'Auto Policy should have a Limit Category');
		}

		// Assert that Homeowners policies have been categorized
		for (VRNA__Policy__c policy : updatedHomePolicies) {
			System.assertNotEquals(null, policy.Limit_Category__c, 'Home Policy should have a Limit Category');
		}
	}
}