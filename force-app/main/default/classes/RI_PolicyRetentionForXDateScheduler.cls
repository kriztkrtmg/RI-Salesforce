@SuppressWarnings('PMD.VariableNamingConventions, ExcessiveParameterList')
global class RI_PolicyRetentionForXDateScheduler implements Database.Batchable<SObject>, Database.Stateful {
	Set<Id> notificationToAccountManagerIds = new Set<Id>();

	global Database.QueryLocator start(Database.BatchableContext BC) {
		// Query all policies where VRNA__X_Date__c is today's date
		return Database.getQueryLocator(
			[
				SELECT
					Id,
					Name,
					VRNA__Next_X_Date__c,
					VRNA__Account__c,
					VRNA__Account__r.VRNA__Email__c,
					VRNA__Account_Manager__r.Email,
					VRNA__Account_Manager__r.Name,
					VRNA__Account_Manager__c
				FROM VRNA__Policy__c
				WHERE
					VRNA__Next_X_Date__c = TODAY
					AND VRNA__Account__r.VRNA__Email__c != NULL
					AND VRNA__Account_Manager__r.Email != NULL
			]
		);
	}

	global void execute(Database.BatchableContext BC, List<VRNA__Policy__c> policyList) {
		List<Messaging.SingleEmailMessage> emails = new List<Messaging.SingleEmailMessage>();

		// Fetch the email template
		EmailTemplate template = [
			SELECT Id
			FROM EmailTemplate
			WHERE DeveloperName = 'Policy_Holder_Retention_on_X_Date'
			LIMIT 1
		];
		//Keeping this if we need to change the sender to org wide
		//List<OrgWideEmailAddress> owea = [SELECT Id FROM OrgWideEmailAddress WHERE Address = 'donotreply@renegadeinsurance.com' LIMIT 1];

		Map<Id, Id> accountVsContactMap = new Map<Id, Id>();
		Map<Id, VRNA__Policy__c> policyMap = new Map<Id, VRNA__Policy__c>();
		List<Id> accountIds = new List<Id>();

		for (VRNA__Policy__c policy : policyList) {
			accountIds.add(policy.VRNA__Account__c);
		}

		List<Contact> contacts = RI_ContactSelector.getContactsByAccountIds(accountIds);

		for (Contact contact : contacts) {
			accountVsContactMap.put(contact.AccountId, contact.Id);
		}

		CustomNotificationType notificationType = [
			SELECT Id, DeveloperName
			FROM CustomNotificationType
			WHERE DeveloperName = 'RetentionEmailFailed'
		];

		for (VRNA__Policy__c policy : policyList) {
			if (!accountVsContactMap.containsKey(policy.VRNA__Account__c)) {
				sendCustomNotification(policy.Id, policy.VRNA__Account_Manager__c, notificationType.Id, policy.Name);
				continue;
			}
			// Create email message
			Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();

			// Set the template, target object
			email.setTemplateId(template.Id);
			email.setTargetObjectId(accountVsContactMap.get(policy.VRNA__Account__c));
			email.setWhatId(policy.Id); // Policy as the related object

			// Set the sender's email address
			email.setReplyTo(policy.VRNA__Account_Manager__r.Email);
			email.setSenderDisplayName(policy.VRNA__Account_Manager__r.Name);

			//Keeping this if we need to change the sender to org wide
			//email.setOrgWideEmailAddressId(owea[0].Id);

			emails.add(email);
			policyMap.put(policy.Id, policy);
		}

		// Send emails
		if (!emails.isEmpty()) {
			List<Messaging.SendEmailResult> results = Messaging.sendEmail(emails);

			if (Test.isRunningTest()) {
				sendCustomNotification(
					emails[0].getWhatId(),
					policyMap.get(emails[0].getWhatId()).VRNA__Account_Manager__c,
					notificationType.Id,
					policyMap.get(emails[0].getWhatId()).Name
				);
			}

			for (Integer i = 0; i < results.size(); i++) {
				if (!results[i].isSuccess()) {
					sendCustomNotification(
						emails[i].getWhatId(),
						policyMap.get(emails[i].getWhatId()).VRNA__Account_Manager__c,
						notificationType.Id,
						policyMap.get(emails[i].getWhatId()).Name
					);
					Logger.error(results[i].getErrors().toString());
				}
			}
			Logger.info('RI_PolicyRetentionForXDateScheduler');
			Logger.info(JSON.serialize(emails));
			Logger.saveLog();
		}
	}

	private void sendCustomNotification(id targetId, String recipientsId, Id notificationTypeId, String policyName) {
		Messaging.CustomNotification notification = new Messaging.CustomNotification();

		notification.setTitle('Policy Holder Retention Failure - Immediate Action Required');
		notification.setBody(
			'The system failed to deliver a policy holder retention email for the policy: ' +
				policyName +
				'. Please follow up manually with the policyholder as soon as possible.'
		);
		notification.setNotificationTypeId(notificationTypeId);
		notification.setTargetId(targetId);

		try {
			System.debug(notification.toString());
			notification.send(new Set<String>{ recipientsId });
		} catch (Exception e) {
			System.debug('Problem sending notification: ' + e.getMessage());
		}
	}

	global void finish(Database.BatchableContext BC) {
		Logger.info('RI_PolicyRetentionForXDateScheduler Batch Completed');
		Logger.saveLog();
	}
}
