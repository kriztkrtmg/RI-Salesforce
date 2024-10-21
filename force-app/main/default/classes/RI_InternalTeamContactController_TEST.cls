@isTest
public class RI_InternalTeamContactController_TEST {
	//Test with Carrier_Internal_Team contact type
	@isTest
	static void testGetFilteredContacts() {
		List<Profile> liteUserprofile = [
			SELECT Id
			FROM Profile
			WHERE Name = 'Veruna Lite User'
		];
		UserRole role = [SELECT Id FROM UserRole WHERE DeveloperName = 'Agency_Staff'];

		User user = RI_TestUtility.createUser('test', 'user', liteUserprofile[0].Id);
		user.UserRoleId = role.Id;
		user.Id = null;
		insert user;

		System.runAs(user) {
			Account account = RI_TestUtility.createAccount('Test Account');
			account.RecordTypeId = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName()
				.get('Carrier_Broker_Billing_Company')
				.getRecordTypeId();
			insert account;

			Contact contact = RI_TestUtility.createContact();
			contact.AccountId = account.Id;
			contact.RecordTypeId = Schema.SObjectType.Contact.getRecordTypeInfosByDeveloperName()
				.get('Carrier_Internal_Team')
				.getRecordTypeId();
			insert contact;

			List<Contact> contacts = RI_CarrierAccountAndContactController.getFilteredContacts(account.Id);

			System.assertEquals(0, contacts.size());
		}

	}

	//Test with out Carrier_Internal_Team contact type
	@isTest
	static void testGetFilteredContactsForNonRestrictedUser() {
		List<Profile> liteUserprofile = [
			SELECT Id
			FROM Profile
			WHERE Name = 'Veruna Lite User'
		];

		UserRole role = [SELECT Id FROM UserRole WHERE DeveloperName = 'Agency_Staff'];

		User user = RI_TestUtility.createUser('test', 'user', liteUserprofile[0].Id);
		user.UserRoleId = role.Id;
		user.Id = null;
		insert user;

		System.runAs(user) {
			Account account = RI_TestUtility.createAccount('Test Account');
			account.RecordTypeId = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName()
				.get('Carrier_Broker_Billing_Company')
				.getRecordTypeId();
			insert account;

			Contact contact = RI_TestUtility.createContact();
			contact.AccountId = account.Id;
			contact.RecordTypeId = Schema.SObjectType.Contact.getRecordTypeInfosByDeveloperName()
				.get('Individual')
				.getRecordTypeId();
			insert contact;

			List<Contact> contacts = RI_CarrierAccountAndContactController.getFilteredContacts(account.Id);
			System.assertEquals(1, contacts.size());
		}

	}
}
