public without sharing class RI_PolicyChangeNonPaymentFollowUpEmail implements Schedulable {
	public void execute(SchedulableContext sc) {
		List<VRNA__Change_Request_Endorsement__c> recordsToProcess = fetchRecords();
		if (recordsToProcess.isEmpty()) {
			return;
		}

		Map<Id, VRNA__Change_Request_Endorsement__c> policyToLatestPCHMap = getPolicyToLatestPCHMap(recordsToProcess);
		sendFollowUpEmails(policyToLatestPCHMap);
	}

	// Helper methods for the execution flow
	private List<VRNA__Change_Request_Endorsement__c> fetchRecords() {
		Date tomorrow = Date.today().addDays(1);
		Date fiveDaysAfter = Date.today().addDays(5);

		return [
			SELECT
				Id,
				VRNA__Cancellation_Reason__c,
				VRNA__Policy__c,
				Types_of_Email_Sent__c,
				VRNA__Policy__r.VRNA__Account__c,
				VRNA__Policy__r.VRNA__Cancellation_Date__c,
				VRNA__Policy__r.VRNA__Billing_Type__c,
				VRNA__Policy__r.VRNA__Policy_Type__c,
				VRNA__Policy__r.VRNA__Policy_Number__c,
				VRNA__Policy__r.VRNA__Account_Manager__r.Name,
				VRNA__Policy__r.VRNA__Account__r.VRNA__First_Name__c,
				VRNA__Policy__r.VRNA__Account__r.Phone,
				VRNA__Policy__r.VRNA__Billing_Company__r.Carrier_Short_Name__c,
				VRNA__Policy__r.VRNA__Billing_Company__r.Insured_Short_Payment_Link__c
			FROM VRNA__Change_Request_Endorsement__c
			WHERE
				VRNA__Cancellation_Reason__c IN ('Non-Payment', 'Insured\'s Request', 'Underwriting Reasons')
				AND VRNA__Type__c = 'Cancellation'
				AND VRNA__Status__c IN ('Finished', 'Completed by System')
				AND VRNA__Is_Pushed__c = TRUE
				AND VRNA__Policy__r.VRNA__Cancellation_Date__c IN (:tomorrow, :fiveDaysAfter)
				AND VRNA__Policy__r.VRNA__Status__c = 'Pending Cancellation'
				AND VRNA__Policy__r.CCV_Policy__c = FALSE
			ORDER BY VRNA__Policy__c, CreatedDate DESC
		];
	}

	private Map<Id, VRNA__Change_Request_Endorsement__c> getPolicyToLatestPCHMap(
		List<VRNA__Change_Request_Endorsement__c> records
	) {
		Map<Id, VRNA__Change_Request_Endorsement__c> policyToLatestPCHMap = new Map<Id, VRNA__Change_Request_Endorsement__c>();

		for (VRNA__Change_Request_Endorsement__c record : records) {
			if (!policyToLatestPCHMap.containsKey(record.VRNA__Policy__c)) {
				policyToLatestPCHMap.put(record.VRNA__Policy__c, record);
			}
		}

		return policyToLatestPCHMap;
	}

	private void sendFollowUpEmails(Map<Id, VRNA__Change_Request_Endorsement__c> policyToLatestPCHMap) {
		List<VRNA__Change_Request_Endorsement__c> recordsToUpdate = new List<VRNA__Change_Request_Endorsement__c>();

		for (VRNA__Change_Request_Endorsement__c record : policyToLatestPCHMap.values()) {
			Integer daysUntilCancellation = Date.today().daysBetween(record.VRNA__Policy__r.VRNA__Cancellation_Date__c);

			if (!isFollowUpEmailSent(record.Types_of_Email_Sent__c, daysUntilCancellation)) {
				RI_DetermineSenderReceiver service = new RI_DetermineSenderReceiver();
				RI_DetermineSenderReceiver.Result result = service.determineSenderReceiver(record.VRNA__Policy__c);

				Boolean isReceiverAllowed = result.isReceiverAllowed;
				String senderName = result.finalSenderUser.Name;

				if (isReceiverAllowed) {
					sendEmail(record, senderName);
					sendSMS(record, daysUntilCancellation);
					record.Types_of_Email_Sent__c = updateEmailSentTypes(
						record.Types_of_Email_Sent__c,
						daysUntilCancellation
					);
					recordsToUpdate.add(record);
				}
			}
		}

		if (!recordsToUpdate.isEmpty()) {
			update recordsToUpdate;
		}
	}

	// Methods related to sending notifications (Email and SMS)
	private void sendEmail(VRNA__Change_Request_Endorsement__c record, String senderName) {
		EmailTemplate template = getEmailTemplate(record);
		Contact contact = fetchContact(record.VRNA__Policy__r.VRNA__Account__c);
		OrgWideEmailAddress orgWideEmail = fetchOrgWideEmail(senderName);

		if (template != null && contact != null && orgWideEmail != null) {
			Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
			mail.setTemplateId(template.Id);
			mail.setTargetObjectId(contact.Id);
			mail.setWhatId(record.VRNA__Policy__c);
            mail.setSenderDisplayName(orgWideEmail.Address);
			mail.setSaveAsActivity(true);
			Messaging.sendEmail(new List<Messaging.SingleEmailMessage>{ mail });
		}
	}

	private void sendSMS(VRNA__Change_Request_Endorsement__c record, Integer daysUntilCancellation) {
		String smsBody = getSMSBody(record, daysUntilCancellation);
		if (smsBody != null && record.VRNA__Policy__r.VRNA__Account__r.Phone != null) {
			TwilioSF.TwilioSendSMS.sendSMSToNumber(record.VRNA__Policy__r.VRNA__Account__r.Phone, smsBody);
		}
	}

	private String getSMSBody(VRNA__Change_Request_Endorsement__c record, Integer daysUntilCancellation) {
		Map<String, Map<Integer, String>> smsTemplates = new Map<String, Map<Integer, String>>{
			'Non-Payment' => new Map<Integer, String>{
				1 => 'Hi [Client First Name], your [Policy Type] insurance, [Policy Number], will cancel tomorrow. Please call 770-723-3933 to ensure coverage. Ignore if paid.',
				5 => 'Hi [Client First Name], your [Carrier Short Name] [Policy Type] insurance will cancel on [Cancellation Date]. Pay online @ [Carrier Short Link] or call 770-723-3933 for continuous protection. Ignore if paid.'
			},
			'Insured\'s Request' => new Map<Integer, String>{
				1 => 'Hi [Client First Name], your [Policy Type] insurance policy will cancel tomorrow. Please call 770-723-3933 to maintain uninterrupted coverage.'
			},
			'Underwriting Reasons' => record.VRNA__Policy__r.VRNA__Billing_Type__c == 'Direct'
				? new Map<Integer, String>{
						1 => 'Hi [Client First Name], your [Policy Type] policy may cancel tomorrow. Call 770-723-3933 asap to ensure coverage. Ignore if reinstated.',
						5 => 'Hi [Client First Name], your [Policy Type] insurance may cancel on [Cancellation Date]. Call 770-723-3933 to discuss options for continuous protection. Ignore if reinstated.'
				}
				: null
		};

		Map<Integer, String> daysToMessageMap = smsTemplates.get(record.VRNA__Cancellation_Reason__c);
		String template = daysToMessageMap != null ? daysToMessageMap.get(daysUntilCancellation) : null;

		if (template == null) {
			return null;
		}

		String clientFirstName = record.VRNA__Policy__r.VRNA__Account__r.VRNA__First_Name__c;
		String policyType = record.VRNA__Policy__r.VRNA__Policy_Type__c;
		String policyNumber = record.VRNA__Policy__r.VRNA__Policy_Number__c;
		String carrierShortName = record.VRNA__Policy__r.VRNA__Billing_Company__r.Carrier_Short_Name__c;
		String carrierShortLink = record.VRNA__Policy__r.VRNA__Billing_Company__r.Insured_Short_Payment_Link__c;

        Date cancellationDate = record.VRNA__Policy__r.VRNA__Cancellation_Date__c;
        DateTime cancellationDateTime = DateTime.newInstance(cancellationDate, Time.newInstance(0, 0, 0, 0)); // Convert Date to DateTime
        String formattedCancellationDate = cancellationDateTime.format('MMM dd, yyyy');

		return template.replace('[Client First Name]', clientFirstName)
			.replace('[Policy Type]', policyType)
			.replace('[Policy Number]', policyNumber)
			.replace('[Carrier Short Name]', carrierShortName)
			.replace('[Carrier Short Link]', carrierShortLink)
			.replace('[Cancellation Date]', formattedCancellationDate);
	}

	private EmailTemplate getEmailTemplate(VRNA__Change_Request_Endorsement__c record) {
		Map<String, String> reasonToTemplate = new Map<String, String>{
			'Underwriting Reasons' => 'UW_Cancellation_Notice_Follow_Up',
			'Insured\'s Request' => 'IR_Cancellation_Notice_Follow_Up',
			'Non-Payment' => (record.VRNA__Policy__r.VRNA__Billing_Type__c == 'Direct')
				? 'NonPayment_Cancellation_Notice_Followup'
				: null
		};
		String templateName = reasonToTemplate.get(record.VRNA__Cancellation_Reason__c);

		if (templateName == null) {
			return null;
		}

		List<EmailTemplate> templates = [
			SELECT Id
			FROM EmailTemplate
			WHERE DeveloperName = :templateName AND IsActive = TRUE
			LIMIT 1
		];

		return templates.isEmpty() ? null : templates[0];
	}

	// Helper methods for email sent tracking and contact fetching
	private Boolean isFollowUpEmailSent(String emailTypesSent, Integer daysUntilCancellation) {
		if (String.isEmpty(emailTypesSent)) {
			return false;
		}
		return (daysUntilCancellation == 5 && emailTypesSent.contains('CF_5_DAY')) ||
			(daysUntilCancellation == 1 && emailTypesSent.contains('CF_1_DAY'));
	}

	private String updateEmailSentTypes(String emailTypesSent, Integer daysUntilCancellation) {
		String newType = (daysUntilCancellation == 5) ? 'CF_5_DAY' : 'CF_1_DAY';
		List<String> emailTypes = String.isNotBlank(emailTypesSent) ? emailTypesSent.split(',') : new List<String>();
		emailTypes.add(newType);
		return String.join(emailTypes, ',');
	}

	private Contact fetchContact(Id accountId) {
		List<Contact> contacts = [
			SELECT Id, Email
			FROM Contact
			WHERE AccountId = :accountId AND Email != NULL
			LIMIT 1
		];
		return contacts.isEmpty() ? null : contacts[0];
	}

	private OrgWideEmailAddress fetchOrgWideEmail(String displayName) {
		List<OrgWideEmailAddress> emails = [
			SELECT Id, Address
			FROM OrgWideEmailAddress
			WHERE DisplayName = :displayName AND IsVerified = TRUE
			LIMIT 1
		];
		return emails.isEmpty() ? null : emails[0];
	}
}