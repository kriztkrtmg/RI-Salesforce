public with sharing class RI_AgentAcquisitionFormController {
	private static void createAgentAcquisitionOutreachForm(Account account) {
		if (account != null) {
			List<Contact> contacts = [
				SELECT Id
				FROM Contact
				WHERE accountId = :account.Id AND email = :account.VRNA__Email__c
				LIMIT 1
			];
			Id contactId = null;
			if (contacts != null && !contacts.isEmpty()) {
				contactId = contacts[0].Id;
			}

			Outreach__c outreach = new Outreach__c();
			outreach.Account__c = account.Id;
			if (contacts != null && !contacts.isEmpty()) {
				outreach.Contact__c = contacts[0].Id;
			} else {
				Contact contact = createContact(account);
				if (contact != null && String.isNotBlank(contact.Id)) {
					outreach.Contact__c = contact.Id;
				}
			}
			outreach.Product_Type__c = 'AGENT_ACQUISITION_FORM';
			outreach.Insurance_Type__c = 'DEFAULT';
			outreach.FlowType__c = 'AGENT_ACQUISITION';

			insert outreach;
		}
	}

	@AuraEnabled(cacheable=false)
	public static String getOrCreateAgentAcquisitionOutreachForm(Id userId) {
		if (userId != null) {
			Account account;
			List<Account> accounts = [
				SELECT
					Id,
					VRNA__Email__c,
					VRNA__First_Name__c,
					VRNA__Last_Name__c,
					Home_Phone_Number__c,
					Phone,
					VRNA__Cell_Phone__c,
					BillingStreet,
					BillingCity,
					BillingStateCode,
					BillingCountryCode,
					BillingPostalCode,
					BillingCountry
				FROM Account
				WHERE VRNA__Producers_User_Record__c = :userId
			];
			if (accounts != null && !accounts.isEmpty()) {
				account = accounts[0];
			} else {
				account = createEmployeeAccount(userId);
			}

			if (account != null) {
				List<Outreach__C> outreaches = [
					SELECT Id, Outreach_URL__c
					FROM Outreach__C
					WHERE Account__c = :account.Id
				];
				if (outreaches != null && !outreaches.isEmpty()) {
					return outreaches[0].Outreach_URL__c;
				} else {
					createAgentAcquisitionOutreachForm(account);
				}
			}
		}
		return null;
	}

	@AuraEnabled
	public static String getAgentAcquisitionOutreachForm(Id userId) {
		if (userId != null) {
			Account account;
			List<Account> accounts = [
				SELECT
					Id,
					VRNA__Email__c,
					VRNA__First_Name__c,
					VRNA__Last_Name__c,
					Home_Phone_Number__c,
					Phone,
					VRNA__Cell_Phone__c,
					BillingStreet,
					BillingCity,
					BillingStateCode,
					BillingCountryCode,
					BillingPostalCode,
					BillingCountry
				FROM Account
				WHERE VRNA__Producers_User_Record__c = :userId
			];

			if (accounts != null && !accounts.isEmpty()) {
				List<Outreach__C> outreaches = [
					SELECT Id, Outreach_URL__c
					FROM Outreach__C
					WHERE Account__c = :accounts[0].Id
				];
				if (outreaches != null && !outreaches.isEmpty()) {
					return outreaches[0].Outreach_URL__c;
				}
			}
		}
		return null;
	}

	private static Account createEmployeeAccount(Id userId) {
		List<User> users = [
			SELECT Id, Name, Email, FirstName, LastName, Phone, MobilePhone, Street, City, State, StateCode, PostalCode
			FROM User
			WHERE Id = :userId
		];
		if (users != null && !users.isEmpty()) {
			Account account = new Account();
			account.RecordTypeId = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName()
				.get('Employee')
				.getRecordTypeId();
			account.VRNA__Producers_User_Record__c = userId;
			account.VRNA__First_Name__c = users[0].FirstName;
			account.VRNA__Last_Name__c = users[0].LastName;
			account.VRNA__Email__c = users[0].Email;
			account.Phone = users[0].Phone;
			account.Home_Phone_Number__c = users[0].Phone;
			account.Name = users[0].Name;
			account.VRNA__Cell_Phone__c = users[0].MobilePhone;
			account.BillingStreet = users[0].Street;
			account.BillingCity = users[0].City;
			account.BillingState = users[0].State;
			account.BillingStateCode = users[0].StateCode;
			account.BillingPostalCode = users[0].PostalCode;
			account.VRNA__Active_Employee__c = true;

			insert account;

			return account;
		}
		return null;
	}

	private static Contact createContact(Account account) {
		if (account != null) {
			Contact contact = new Contact();
			contact.RecordTypeId = Schema.SObjectType.Contact.getRecordTypeInfosByDeveloperName()
				.get('Business')
				.getRecordTypeId();
			contact.FirstName = account.VRNA__First_Name__c;
			contact.LastName = account.VRNA__Last_Name__c;
			contact.Phone = account.Phone;
			contact.HomePhone = account.Home_Phone_Number__c;
			contact.MobilePhone = account.VRNA__Cell_Phone__c;
			contact.MailingStreet = account.BillingStreet;
			contact.MailingCity = account.BillingCity;
			contact.MailingStateCode = account.BillingStateCode;
			contact.MailingCountryCode = account.BillingCountryCode;
			contact.MailingPostalCode = account.BillingPostalCode;
			contact.MailingCountry = account.BillingCountry;
			contact.Email = account.VRNA__Email__c;
			contact.AccountId = account.Id;

			insert contact;

			return contact;
		}
		return null;
	}
}
