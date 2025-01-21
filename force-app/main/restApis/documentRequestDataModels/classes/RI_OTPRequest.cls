public without sharing class RI_OTPRequest {
	public String otp;
	public String toEmailAddress;
	public String accountId;
	public String accountName;

	private static final String EMAIL_TEMPLATE_NAME = 'Client_OTP_Email';
	private static final String SALESFORCE_NO_REPLY_EMAIL_ADDRESS = 'donotreply@renegadeinsurance.com';

	private static String templateStartText = 'complete your request';

	public class MissingFieldException extends Exception {
	}

	public void sendOtpEmail() {
		if (!String.isBlank(accountId)) {
			templateStartText = 'login to the Renegade Customer Portal';
			Account account = [
				SELECT Id, VRNA__Email__c, VRNA__First_Name__c, VRNA__Last_Name__c
				FROM Account
				WHERE Id = :accountId
				LIMIT 1
			];
			if (account != null && !String.isBlank(account.VRNA__Email__c)) {
				toEmailAddress = account.VRNA__Email__c;
			}

			accountName = !String.isBlank(account.VRNA__First_Name__c)
				? account.VRNA__First_Name__c
				: account.VRNA__Last_Name__c;
		}

		if (String.isBlank(toEmailAddress) || String.isBlank(otp)) {
			throw new MissingFieldException('Required fields are missing.');
		}

		EmailTemplate emailTemplate = [
			SELECT Id, HtmlValue
			FROM EmailTemplate
			WHERE DeveloperName = :EMAIL_TEMPLATE_NAME
			LIMIT 1
		];

		// Fetch Org-Wide Email Address for sender identity
		List<OrgWideEmailAddress> owea = [
			SELECT Id
			FROM OrgWideEmailAddress
			WHERE Address = :SALESFORCE_NO_REPLY_EMAIL_ADDRESS
			LIMIT 1
		];

		List<Messaging.SingleEmailMessage> emailsToSend = new List<Messaging.SingleEmailMessage>();

		Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
		// Select the appropriate email template based on the condition
		email.setTemplateId(emailTemplate.Id);
		// Set email properties
		email.setSaveAsActivity(false);
		email.setUseSignature(false);

		// Set the Org-Wide Email Address if available
		if (!owea.isEmpty()) {
			email.setOrgWideEmailAddressId(owea[0].Id);
		}

		// Set recipient's email address
		email.setToAddresses(new List<String>{ toEmailAddress });

		// Set OTP string in the email body and subject
		String emailBody = emailTemplate.HtmlValue.replace('{{OTP}}', otp)
			.replace('{{CUSTOMER_FIRST_NAME}}', accountName != null ? accountName : 'Customer')
			.replace('{{TEMPLATE_START_TEXT}}', templateStartText);
		email.setHtmlBody(emailBody);
		email.setSubject('Your One-Time Password (OTP) is here.');

		emailsToSend.add(email);

		if (!emailsToSend.isEmpty()) {
			sendEmails(emailsToSend);
		}
	}

	private static void sendEmails(List<Messaging.SingleEmailMessage> emails) {
		List<Messaging.SendEmailResult> emailResults = Messaging.sendEmail(emails);
		boolean errored = false;

		for (Messaging.SendEmailResult result : emailResults) {
			if (!result.isSuccess()) {
				Logger.error('Failed to send email notification: ' + result.getErrors()[0].getMessage());
				errored = true;
			}
		}

		if (errored) {
			Logger.saveLog();
		}
	}
}
