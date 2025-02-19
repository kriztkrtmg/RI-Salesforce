@SuppressWarnings('PMD.ApexSOQLInjection')
public with sharing class RI_AgentAcquisitionFormController {
	public static final String AGENT_ACQUISITION_FORM_EMAIL_TEMPLATE_NAME = 'Agent_Onboarding_Form_Followup';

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
	public static Outreach__C getOrCreateAgentAcquisitionOutreachForm(Id recordId) {
		if (recordId != null) {
			Account account;
			List<Account> accounts = fetchAccounts(recordId);

			if (accounts != null && !accounts.isEmpty()) {
				account = accounts[0];
			} else {
				account = createEmployeeAccount(recordId);
			}

			if (account != null) {
				List<Outreach__C> outreaches = [
					SELECT Id, Outreach_URL__c
					FROM Outreach__C
					WHERE Account__c = :account.Id AND IsRemoved__c = FALSE
					ORDER BY CreatedDate DESC
					LIMIT 1
				];
				if (outreaches != null && !outreaches.isEmpty()) {
					return outreaches[0];
				} else {
					createAgentAcquisitionOutreachForm(account);
				}
			}
		}
		return null;
	}

	@AuraEnabled
	public static Outreach__c getAgentAcquisitionOutreachForm(Id recordId) {
		if (recordId != null) {
			Account account;
			List<Account> accounts = fetchAccounts(recordId);

			if (accounts != null && !accounts.isEmpty()) {
				List<Outreach__C> outreaches = [
					SELECT Id, Outreach_URL__c
					FROM Outreach__C
					WHERE Account__c = :accounts[0].Id AND IsRemoved__c = FALSE
					ORDER BY CreatedDate DESC
					LIMIT 1
				];
				if (outreaches != null && !outreaches.isEmpty()) {
					return outreaches[0];
				}
			}
		}
		return null;
	}

	private static List<Account> fetchAccounts(Id recordId) {
		String recordSObjectType = recordId.getSObjectType().getDescribe().getName();
		String query =
			'SELECT Id, VRNA__Email__c, VRNA__First_Name__c, VRNA__Last_Name__c, ' +
			'Home_Phone_Number__c, Phone, VRNA__Cell_Phone__c, BillingStreet, BillingCity, ' +
			'BillingStateCode, BillingCountryCode, BillingPostalCode, BillingCountry ' +
			'FROM Account WHERE ';

		if (recordSObjectType == 'Account') {
			query += 'Id = :recordId';
			return Database.query(query);
		} else if (recordSObjectType == 'User') {
			query += 'VRNA__Producers_User_Record__c = :recordId';
			return Database.query(query);
		}

		return null;
	}

	private static Account createEmployeeAccount(Id userId) {
		List<User> users = [
			SELECT
				Id,
				Name,
				Email,
				FirstName,
				LastName,
				Phone,
				MobilePhone,
				Street,
				City,
				State,
				StateCode,
				PostalCode,
				VRNA__Branch__c,
				VRNA__Agency__c,
				CountryCode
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
			account.BillingCountryCode = users[0].CountryCode;
			account.Branch__c = users[0].VRNA__Branch__c;
			account.Agency__c = users[0].VRNA__Agency__c;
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

	@AuraEnabled
	public static void removeOutreach(String outreachId) {
		if (outreachId != null) {
			Outreach__C outreach = [
				SELECT Id
				FROM Outreach__C
				WHERE Id = :outreachId AND IsRemoved__C = FALSE
			];
			if (outreach != null) {
				outreach.IsRemoved__c = true;
				update outreach;
			}
		}
	}

	@AuraEnabled
	public static void sendFollowUpEmail(Id outreachId) {
		try {
			// Fetch the AccountId from Outreach__c
			Id accountId = [
				SELECT Account__c
				FROM Outreach__c
				WHERE Id = :outreachId
				LIMIT 1
			]
			.Account__c;

			// Fetch the Contact related to the Account
			Contact contact = [
				SELECT Id
				FROM Contact
				WHERE AccountId = :accountId AND Email != NULL
				LIMIT 1
			];

			// Fetch the Template related to the Account
			Id templateId = [
				SELECT Id
				FROM EmailTemplate
				WHERE DeveloperName = :AGENT_ACQUISITION_FORM_EMAIL_TEMPLATE_NAME
				LIMIT 1
			]
			.Id;

			if (templateId != null && contact != null) {
				RI_EmailController.sendEmail(
					null,
					'donotreply@renegadeinsurance.com',
					null,
					null,
					null,
					null,
					null,
					String.valueOf(templateId),
					outreachId,
					contact.Id
				);
			} else {
				throw new AuraHandledException('Account information missing.');
			}
		} catch (Exception e) {
			Logger.error('Error during sending Agent acquisition followup email: ' + e);
			Logger.saveLog();
		}
	}
}
