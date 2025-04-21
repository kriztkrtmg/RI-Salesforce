@SuppressWarnings('PMD.VariableNamingConventions, PMD.ExcessiveParameterList')
public class RI_PolicyRenewalReminderScheduler implements Database.Batchable<SObject>, Schedulable {
	Set<Id> notificationToAccountManagerIds = new Set<Id>();

	public Database.QueryLocator start(Database.BatchableContext BC) {
		return Database.getQueryLocator(
			[
				SELECT
					Id,
					Name,
					VRNA__Expiration_Date__c,
					VRNA__Status__c,
					VRNA__Account__c,
					VRNA__Account_Manager__r.Email,
					VRNA__Account_Manager__r.X18_Digit_ID__c,
					VRNA__Department__c
				FROM VRNA__Policy__c
				WHERE
					((VRNA__Expiration_Date__c = :Date.today().addDays(60)
					AND VRNA__Department__c = 'Personal')
					OR (VRNA__Expiration_Date__c = :Date.today().addDays(90)
					AND VRNA__Department__c = 'Commercial'))
					AND VRNA__Status__c NOT IN ('Cancelled', 'Not Written (Not Sold)', 'Flat Cancelled', 'Non-Renewed')
					AND RecordType.DeveloperName IN ('Written_P_and_C', 'Written_PL')
					AND VRNA__Account_Manager__c != NULL
			]
		);
	}

	public void execute(Database.BatchableContext BC, List<VRNA__Policy__c> policyList) {
		List<Messaging.SingleEmailMessage> emails = new List<Messaging.SingleEmailMessage>();
		Map<Id, Id> accountVsContactMap = new Map<Id, Id>();
		Map<String, Id> emailVsOWEAMap = new Map<String, Id>();
		Map<String, Id> templatesMap = new Map<String, Id>();
		Map<String, Account> employeeAccountMap = new Map<String, Account>();
		Set<Id> accountIds = new Set<Id>();
		Set<Id> accountManagerIds = new Set<Id>();
		Set<Id> employeeAccountIds = new Set<Id>();

		for (VRNA__Policy__c policy : policyList) {
			accountIds.add(policy.VRNA__Account__c);
			accountManagerIds.add(policy.VRNA__Account_Manager__c);
		}

		List<EmailTemplate> templates = [
			SELECT Id, DeveloperName
			FROM EmailTemplate
			WHERE DeveloperName IN ('Upcoming_PL_Renewal_Reminder_Template', 'Upcoming_CL_Renewal_Reminder_Template')
		];

		for (EmailTemplate template : templates) {
			templatesMap.put(template.DeveloperName, template.Id);
		}

		List<Contact> contacts = RI_ContactSelector.getContactsByAccountIds(new List<Id>(accountIds));

		for (Contact contact : contacts) {
			accountVsContactMap.put(contact.AccountId, contact.Id);
		}

		List<User> employeeUsers = [
			SELECT Id, X18_Digit_ID__c
			FROM User
			WHERE Id IN :accountManagerIds
		];

		for (User user : employeeUsers) {
			employeeAccountIds.add(user.X18_Digit_ID__c);
		}

		List<Account> employeeAccounts = [
			SELECT Id, VRNA__Producers_User_Record__c, Is_Self_Service_Producer__c
			FROM Account
			WHERE
				VRNA__Producers_User_Record__c IN :employeeAccountIds
				AND VRNA__Active_Employee__c = TRUE
				AND RecordType.DeveloperName = 'Employee'
		];

		for (Account account : employeeAccounts) {
			employeeAccountMap.put(account.VRNA__Producers_User_Record__c, account);
		}

		List<OrgWideEmailAddress> oweas = [
			SELECT Id, Address
			FROM OrgWideEmailAddress
			WHERE Address = 'donotreply@renegadeinsurance.com' AND IsVerified = TRUE
			LIMIT 1
		];

		for (VRNA__Policy__c policy : policyList) {
			String templateDeveloperName = (policy.VRNA__Department__c.equals('Commercial') ||
				policy.VRNA__Department__c.equals('Trucking'))
				? 'Upcoming_CL_Renewal_Reminder_Template'
				: 'Upcoming_PL_Renewal_Reminder_Template';

			if (
				accountVsContactMap.containsKey(policy.VRNA__Account__c) &&
				templatesMap.containsKey(templateDeveloperName) &&
				!oweas.isEmpty() &&
				employeeAccountMap.containsKey(policy.VRNA__Account_Manager__r.X18_Digit_ID__c) &&
				!employeeAccountMap.get(policy.VRNA__Account_Manager__r.X18_Digit_ID__c).Is_Self_Service_Producer__c
			) {
				Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();

				email.setTemplateId(templatesMap.get(templateDeveloperName));
				email.setTargetObjectId(accountVsContactMap.get(policy.VRNA__Account__c));
				email.setWhatId(policy.Id);
				email.setOrgWideEmailAddressId(oweas[0].Id);
				email.setReplyTo(policy.VRNA__Account_Manager__r.Email);
				email.setCcAddresses(new List<String>{ policy.VRNA__Account_Manager__r.Email });

				emails.add(email);
			}
		}

		if (!emails.isEmpty()) {
			List<Messaging.SendEmailResult> results = Messaging.sendEmail(emails, false);
			for (Messaging.SendEmailResult result : results) {
				if (result.isSuccess()) {
					continue;
				}
				Logger.error('Failed to send email notification: ' + result.getErrors()[0].getMessage());
			}
			Logger.saveLog();
		}
	}

	public void execute(SchedulableContext schedulableContext) {
		Database.executeBatch(this);
	}

	public void finish(Database.BatchableContext BC) {
		Logger.info('RI_PolicyRenewalReminderScheduler Batch Completed');
		Logger.saveLog();
	}
}
