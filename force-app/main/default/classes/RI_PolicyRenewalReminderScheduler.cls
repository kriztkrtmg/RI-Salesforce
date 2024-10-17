@SuppressWarnings('PMD.VariableNamingConventions, PMD.ExcessiveParameterList, PMD.CognitiveComplexity')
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
					VRNA__Department__c
				FROM VRNA__Policy__c
				WHERE
					((VRNA__Expiration_Date__c = :Date.today().addDays(60)
					AND VRNA__Department__c = 'Personal')
					OR (VRNA__Expiration_Date__c = :Date.today().addDays(90)
					AND VRNA__Department__c = 'Commercial'))
					AND VRNA__Status__c NOT IN ('Cancelled', 'Not Written (Not Sold)', 'Flat Cancelled', 'Non-Renewed')
			]
		);
	}

	public void execute(Database.BatchableContext BC, List<VRNA__Policy__c> policyList) {
		List<Messaging.SingleEmailMessage> emails = new List<Messaging.SingleEmailMessage>();
		Map<Id, Id> accountVsContactMap = new Map<Id, Id>();
		Map<String, Id> emailVsOWEAMap = new Map<String, Id>();
		Map<String, Id> templatesMap = new Map<String, Id>();
		List<Id> accountIds = new List<Id>();
		Set<String> accountManagerEmailAddresses = new Set<String>();

		for (VRNA__Policy__c policy : policyList) {
			accountIds.add(policy.VRNA__Account__c);
			if (policy.VRNA__Account_Manager__r != null && String.isNotBlank(policy.VRNA__Account_Manager__r.Email)) {
				accountManagerEmailAddresses.add(policy.VRNA__Account_Manager__r.Email);
			}
		}

		List<EmailTemplate> templates = [
			SELECT Id, DeveloperName
			FROM EmailTemplate
			WHERE DeveloperName IN ('Upcoming_PL_Renewal_Reminder_Template', 'Upcoming_CL_Renewal_Reminder_Template')
		];

		for (EmailTemplate template : templates) {
			templatesMap.put(template.DeveloperName, template.Id);
		}

		List<Contact> contacts = RI_ContactSelector.getContactsByAccountIds(accountIds);

		for (Contact contact : contacts) {
			accountVsContactMap.put(contact.AccountId, contact.Id);
		}

		List<OrgWideEmailAddress> oweas = [
			SELECT Id, Address
			FROM OrgWideEmailAddress
			WHERE Address IN :accountManagerEmailAddresses AND IsVerified = TRUE
		];

		for (OrgWideEmailAddress owea : oweas) {
			emailVsOWEAMap.put(owea.Address, owea.Id);
		}

		for (VRNA__Policy__c policy : policyList) {
			String templateDeveloperName = (policy.VRNA__Department__c.equals('Commercial') ||
				policy.VRNA__Department__c.equals('Trucking'))
				? 'Upcoming_CL_Renewal_Reminder_Template'
				: 'Upcoming_PL_Renewal_Reminder_Template';

			if (
				accountVsContactMap.containsKey(policy.VRNA__Account__c) &&
				templatesMap.containsKey(templateDeveloperName) &&
				emailVsOWEAMap.containsKey(policy.VRNA__Account_Manager__r.Email)
			) {
				Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();

				email.setTemplateId(templatesMap.get(templateDeveloperName));
				email.setTargetObjectId(accountVsContactMap.get(policy.VRNA__Account__c));
				email.setWhatId(policy.Id);
				email.setOrgWideEmailAddressId(emailVsOWEAMap.get(policy.VRNA__Account_Manager__r.Email));

				emails.add(email);
			}
		}

		if (!emails.isEmpty()) {
			List<Messaging.SendEmailResult> results = Messaging.sendEmail(emails);
			Logger.info('RI_PolicyRenewalReminderScheduler');
			Logger.info(JSON.serialize(emails));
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
