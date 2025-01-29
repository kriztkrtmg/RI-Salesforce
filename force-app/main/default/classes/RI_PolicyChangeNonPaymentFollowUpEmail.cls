@SuppressWarnings('PMD.ApexCRUDViolation')
public without sharing class RI_PolicyChangeNonPaymentFollowUpEmail implements Schedulable {
	public void execute(SchedulableContext sc) {
		List<VRNA__Change_Request_Endorsement__c> recordsToProcess = fetchRecords();
		if (recordsToProcess.isEmpty()) {
			return;
		}

		Map<Id, VRNA__Change_Request_Endorsement__c> policyToLatestPCHMap = getPolicyToLatestPCHMap(recordsToProcess);
		processNotifications(policyToLatestPCHMap);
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
				AND ((NOT (VRNA__Policy__r.VRNA__Superseded_By__r.RecordType.DeveloperName LIKE 'Written%'
				OR (VRNA__Policy__r.VRNA__Superseded_By__r.RecordType.DeveloperName LIKE 'Remarket%'
				AND VRNA__Policy__r.VRNA__Superseded_By__r.VRNA__Status__c = 'Pending')))
				OR VRNA__Policy__r.VRNA__Superseded_By__c = NULL)
			ORDER BY VRNA__Policy__c, CreatedDate DESC
		];
	}

	private Map<Id, VRNA__Change_Request_Endorsement__c> getPolicyToLatestPCHMap(
		List<VRNA__Change_Request_Endorsement__c> records
	) {
		Map<Id, VRNA__Change_Request_Endorsement__c> policyToLatestPCHMap = new Map<Id, VRNA__Change_Request_Endorsement__c>();

		// Iterate through the sorted list, and add the first occurrence of each policy
		for (VRNA__Change_Request_Endorsement__c record : records) {
			if (!policyToLatestPCHMap.containsKey(record.VRNA__Policy__c)) {
				policyToLatestPCHMap.put(record.VRNA__Policy__c, record);
			}
		}

		return policyToLatestPCHMap;
	}

	// Process notifications for each record
	private void processNotifications(Map<Id, VRNA__Change_Request_Endorsement__c> recordsMap) {
		List<VRNA__Change_Request_Endorsement__c> updates = new List<VRNA__Change_Request_Endorsement__c>();
		for (VRNA__Change_Request_Endorsement__c record : recordsMap.values()) {
			Integer daysUntilCancellation = Date.today().daysBetween(record.VRNA__Policy__r.VRNA__Cancellation_Date__c);

			if (shouldSendNotification(record.Types_of_Email_Sent__c, daysUntilCancellation)) {
				RI_DetermineSenderReceiver.Result senderReceiverInfo = new RI_DetermineSenderReceiver()
					.determineSenderReceiver(record.VRNA__Policy__c);
				String senderName = senderReceiverInfo.finalSenderUser.Name;

				if (senderReceiverInfo.isReceiverAllowed) {
					record = sendNotification(record, daysUntilCancellation, senderName);
					updates.add(record);
				}
			}
		}
		if (!updates.isEmpty()) {
			update updates;
		}
	}

	private Boolean shouldSendNotification(String emailTypesSent, Integer daysUntilCancellation) {
		return String.isEmpty(emailTypesSent) ||
			(daysUntilCancellation == 5 && !emailTypesSent.contains('CF_5_DAY')) ||
			(daysUntilCancellation == 1 && !emailTypesSent.contains('CF_1_DAY'));
	}

	// Send email and SMS notifications
	private VRNA__Change_Request_Endorsement__c sendNotification(
		VRNA__Change_Request_Endorsement__c record,
		Integer daysUntilCancellation,
		String senderName
	) {
		// Email setup
		EmailTemplate template = getEmailTemplate(record, daysUntilCancellation);
		Contact contact = fetchContact(record.VRNA__Policy__r.VRNA__Account__c);
		OrgWideEmailAddress orgEmail = fetchOrgWideEmail(senderName);

		// SMS setup
		String smsBody = getSMSBody(record, daysUntilCancellation);
		String phone = record.VRNA__Policy__r.VRNA__Account__r.Phone;

		// Send email
		if (template != null && contact != null && orgEmail != null) {
			Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
			email.setTemplateId(template.Id);
			email.setTargetObjectId(contact.Id);
			email.setWhatId(record.VRNA__Policy__c);
			email.setSenderDisplayName(orgEmail.Address);
			email.setSaveAsActivity(true);
			Messaging.sendEmail(new List<Messaging.SingleEmailMessage>{ email });

			// Update the email sent tracking information
			record.Types_of_Email_Sent__c = updateEmailTypesSent(record.Types_of_Email_Sent__c, daysUntilCancellation);
		}

		// Send SMS
		if (smsBody != null && phone != null && contact != null) {
			TwilioSF.TwilioSendSMS.sendSMSToNumber(phone, smsBody, contact.Id);
		}

		return record;
	}

	private String updateEmailTypesSent(String emailTypesSent, Integer daysUntilCancellation) {
		String type = daysUntilCancellation == 5 ? 'CF_5_DAY' : 'CF_1_DAY';
		List<String> types = String.isNotBlank(emailTypesSent) ? emailTypesSent.split(',') : new List<String>();
		types.add(type);
		return String.join(types, ',');
	}

	private EmailTemplate getEmailTemplate(VRNA__Change_Request_Endorsement__c record, Integer daysUntilCancellation) {
		Map<String, String> reasonToTemplate = new Map<String, String>{
			'Underwriting Reasons' => 'UW_Cancellation_Notice_Follow_Up',
			'Insured\'s Request' => daysUntilCancellation == 1 ? 'IR_Cancellation_Notice_Follow_Up' : null,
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

	private String getSMSBody(VRNA__Change_Request_Endorsement__c record, Integer daysUntilCancellation) {
		Map<String, Map<Integer, String>> smsTemplates = new Map<String, Map<Integer, String>>{
			'Underwriting Reasons' => new Map<Integer, String>{
				1 => 'Hi {0}, your {1} policy may cancel tomorrow. Call 770-723-3933 asap to ensure coverage. Ignore if reinstated.',
				5 => 'Hi {0}, your {1} insurance may cancel on {5}. Call 770-723-3933 to discuss options for continuous protection. Ignore if reinstated.'
			},
			'Insured\'s Request' => new Map<Integer, String>{
				1 => 'Hi {0}, your {1} insurance policy will cancel tomorrow. Please call 770-723-3933 to maintain uninterrupted coverage.'
			},
			'Non-Payment' => (record.VRNA__Policy__r.VRNA__Billing_Type__c == 'Direct')
				? new Map<Integer, String>{
						1 => 'Hi {0}, your {1} insurance, {2}, will cancel tomorrow. Please call 770-723-3933 to ensure coverage. Ignore if paid.',
						5 => 'Hi {0}, your {3} {1} insurance will cancel on {5}. Pay online @ {4} or call 770-723-3933 for continuous protection. Ignore if paid.'
				  }
				: null
		};

		// Check if the map exists for the cancellation reason
		Map<Integer, String> daysToMessageMap = smsTemplates.get(record.VRNA__Cancellation_Reason__c);

		// If the map or template for daysUntilCancellation is null, return null early
		String template = (daysToMessageMap != null) ? daysToMessageMap.get(daysUntilCancellation) : null;
		if (template == null) {
			return null;
		}

		// Retrieve necessary fields only once
		String clientFirstName = record.VRNA__Policy__r.VRNA__Account__r.VRNA__First_Name__c; // {0}
		String policyType = record.VRNA__Policy__r.VRNA__Policy_Type__c; // {1}
		String policyNumber = record.VRNA__Policy__r.VRNA__Policy_Number__c; // {2}
		String carrierShortName = record.VRNA__Policy__r.VRNA__Billing_Company__r.Carrier_Short_Name__c; // {3}
		String carrierShortLink = record.VRNA__Policy__r.VRNA__Billing_Company__r.Insured_Short_Payment_Link__c; // {4}
		String formattedCancellationDate = DateTime.newInstance(
				record.VRNA__Policy__r.VRNA__Cancellation_Date__c,
				Time.newInstance(0, 0, 0, 0)
			)
			.format('MMM dd, yyyy'); // {5}

		// Use String.format to replace placeholders in the template with actual values
		return String.format(
			template,
			new List<String>{
				clientFirstName,
				policyType,
				policyNumber,
				carrierShortName,
				carrierShortLink,
				formattedCancellationDate
			}
		);
	}
}
