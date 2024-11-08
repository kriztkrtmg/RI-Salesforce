@isTest
private class RI_Agency_TEST {
	// Positive Test Case
	@isTest
	private static void testAddressesPrefill() {
		User adminUser = RI_TestUtility.createAdminUser();

		// Create mock accounts
		System.runAs(adminUser) {
			Agency__c agency = new Agency__c(Agency_Type__c = 'Platform', Agency_Status__c = 'Active');
			agency.Name = 'PlatformTest';
			agency.Office_Location__City__s = 'Monroe';
			agency.Office_Location__CountryCode__s = 'US';
			agency.Office_Location__GeocodeAccuracy__s = 'NearAddress';
			agency.Office_Location__Latitude__s = 41.2345;
			agency.Office_Location__Longitude__s = -85.6729;
			agency.Office_Location__PostalCode__s = '30655';
			agency.Office_Location__StateCode__s = 'GA';
			agency.Office_Location__Street__s = '655 Unisia Drive';
			agency.Mailing_Same_as_Office_Location__c = true;
			agency.Billing_Address_Same_as_Mailing__c = true;
			insert agency;

			// Verify the result
			Agency__c agencyToTest = [
				SELECT
					Id,
					Mailing_Address__City__s,
					Mailing_Address__CountryCode__s,
					Mailing_Address__GeocodeAccuracy__s,
					Mailing_Address__Latitude__s,
					Mailing_Address__Longitude__s,
					Mailing_Address__PostalCode__s,
					Mailing_Address__StateCode__s,
					Mailing_Address__Street__s,
					Billing_Address__City__s,
					Billing_Address__CountryCode__s,
					Billing_Address__GeocodeAccuracy__s,
					Billing_Address__Latitude__s,
					Billing_Address__Longitude__s,
					Billing_Address__PostalCode__s,
					Billing_Address__StateCode__s,
					Billing_Address__Street__s
				FROM Agency__c
				WHERE Id = :agency.Id
			];

			// Assert that the mailing and billing address fields were updated correctly
			System.assertEquals(
				agency.Office_Location__City__s,
				agencyToTest.Mailing_Address__City__s,
				'Mailing: City did not update successfully'
			);
			System.assertEquals(
				agency.Office_Location__CountryCode__s,
				agencyToTest.Mailing_Address__CountryCode__s,
				'Mailing: CountryCode did not update successfully'
			);
			System.AssertEquals(
				agency.Office_Location__GeocodeAccuracy__s,
				agencyToTest.Mailing_Address__GeocodeAccuracy__s,
				'Mailing: GeocodeAccuracy did not update successfully'
			);
			System.AssertEquals(
				agency.Office_Location__Latitude__s,
				agencyToTest.Mailing_Address__Latitude__s,
				'Mailing: Latitude did not update successfully'
			);
			System.AssertEquals(
				agency.Office_Location__Longitude__s,
				agencyToTest.Mailing_Address__Longitude__s,
				'Mailing: Longitude did not update successfully'
			);
			System.AssertEquals(
				agency.Office_Location__PostalCode__s,
				agencyToTest.Mailing_Address__PostalCode__s,
				'Mailing: PostalCode did not update successfully'
			);
			System.AssertEquals(
				agency.Office_Location__StateCode__s,
				agencyToTest.Mailing_Address__StateCode__s,
				'Mailing: StateCode did not update successfully'
			);
			System.AssertEquals(
				agency.Office_Location__Street__s,
				agencyToTest.Mailing_Address__Street__s,
				'Mailing: Street did not update successfully'
			);
			System.AssertEquals(
				agency.Office_Location__City__s,
				agencyToTest.Billing_Address__City__s,
				'Billing: City did not update successfully'
			);
			System.AssertEquals(
				agency.Office_Location__CountryCode__s,
				agencyToTest.Billing_Address__CountryCode__s,
				'Billing: CountryCode did not update successfully'
			);
			System.AssertEquals(
				agency.Office_Location__GeocodeAccuracy__s,
				agencyToTest.Billing_Address__GeocodeAccuracy__s,
				'Billing: GeocodeAccuracy did not update successfully'
			);
			System.AssertEquals(
				agency.Office_Location__Latitude__s,
				agencyToTest.Billing_Address__Latitude__s,
				'Billing: Latitude did not update successfully'
			);
			System.AssertEquals(
				agency.Office_Location__Longitude__s,
				agencyToTest.Billing_Address__Longitude__s,
				'Billing: Longitude did not update successfully'
			);
			System.AssertEquals(
				agency.Office_Location__PostalCode__s,
				agencyToTest.Billing_Address__PostalCode__s,
				'Billing: PostalCode did not update successfully'
			);
			System.AssertEquals(
				agency.Office_Location__StateCode__s,
				agencyToTest.Billing_Address__StateCode__s,
				'Billing: StateCode did not update successfully'
			);
			System.AssertEquals(
				agency.Office_Location__Street__s,
				agencyToTest.Billing_Address__Street__s,
				'Billing: Street did not update successfully'
			);
		}
	}

	// Negative Test Case 1: Mailing_Same_as_Office_Location__c is false
	@isTest
	private static void testMailingSameAsOfficeLocationFalse() {
		User adminUser = RI_TestUtility.createAdminUser();

		System.runAs(adminUser) {
			Agency__c agency = new Agency__c(Agency_Type__c = 'Platform', Agency_Status__c = 'Active');
			agency.Name = 'PlatformTest';
			agency.Office_Location__City__s = 'Monroe';
			agency.Office_Location__CountryCode__s = 'US';
			agency.Mailing_Same_as_Office_Location__c = false; // Setting this flag to false
			insert agency;

			// Verify that mailing address fields were not updated
			Agency__c agencyToTest = [
				SELECT Mailing_Address__City__s
				FROM Agency__c
				WHERE Id = :agency.Id
			];
			System.assertNotEquals(
				'Monroe',
				agencyToTest.Mailing_Address__City__s,
				'Mailing address should not be updated when Mailing_Same_as_Office_Location__c is false'
			);
		}
	}

	// Negative Test Case 2: Billing_Address_Same_as_Mailing__c is false
	@isTest
	private static void testBillingSameAsMailingFalse() {
		User adminUser = RI_TestUtility.createAdminUser();

		System.runAs(adminUser) {
			Agency__c agency = new Agency__c(Agency_Type__c = 'Platform', Agency_Status__c = 'Active');
			agency.Name = 'PlatformTest';
			agency.Mailing_Same_as_Office_Location__c = true;
			agency.Billing_Address_Same_as_Mailing__c = false; // Setting this flag to false
			insert agency;

			// Verify that billing address fields were not updated
			Agency__c agencyToTest = [
				SELECT Billing_Address__City__s
				FROM Agency__c
				WHERE Id = :agency.Id
			];
			System.assertNotEquals(
				'Monroe',
				agencyToTest.Billing_Address__City__s,
				'Billing address should not be updated when Billing_Address_Same_as_Mailing__c is false'
			);
		}
	}

	// Negative Test Case 3: Both flags are false
	@isTest
	private static void testBothFlagsFalse() {
		User adminUser = RI_TestUtility.createAdminUser();

		System.runAs(adminUser) {
			Agency__c agency = new Agency__c(Agency_Type__c = 'Platform', Agency_Status__c = 'Active');
			agency.Name = 'PlatformTest';
			agency.Mailing_Same_as_Office_Location__c = false; // Setting both flags to false
			agency.Billing_Address_Same_as_Mailing__c = false;
			insert agency;

			// Verify that neither address is updated
			Agency__c agencyToTest = [
				SELECT Mailing_Address__City__s, Billing_Address__City__s
				FROM Agency__c
				WHERE Id = :agency.Id
			];
			System.assertEquals(
				null,
				agencyToTest.Mailing_Address__City__s,
				'Mailing address should not be updated when flag is false'
			);
			System.assertEquals(
				null,
				agencyToTest.Billing_Address__City__s,
				'Billing address should not be updated when flag is false'
			);
		}
	}
}
