/**
 * @description Service class for handling Ascend Checkout email operations.
 *              Handles email template retrieval, email creation, and sending.
 * @author Sumee
 * @date 2026-01-21
 */
@SuppressWarnings('PMD.ApexCRUDViolation')
public with sharing class RI_AscendCheckoutEmailService {
    private static final String FINANCE_TEAM_EMAIL = 'agencyfinance@renegadeinsurance.com';
    private static final String SENDER_EMAIL = 'donotreply@renegadeinsurance.com';
    private static final String TEMPLATE_INITIATED = 'Ascend_Checkout_Task_Created';
    private static final String TEMPLATE_COMPLETED = 'Ascend_Checkout_Completed_Policy';
    private static final String TEMPLATE_PAYMENT_SUCCESSFUL = 'Payment_Successful_Policy';

    /**
     * @description Sends the first email (Ascend Checkout Initiated) and stores its Message-ID
     * @param billing Billing record
     * @param policyId Policy record ID
     */
    public static void sendInitiatedEmail(AcctSeed__Billing__c billing, Id policyId) {
        if (billing.Ascend_First_Email_Sent__c) {
            return;
        }

        EmailComponents components = getEmailComponents(TEMPLATE_INITIATED);
        if (components == null) {
            return;
        }

        Messaging.SingleEmailMessage mail = createEmailMessage(components, billing.Id);
        Messaging.SendEmailResult[] results = Messaging.sendEmail(new List<Messaging.SingleEmailMessage>{ mail });

        if (isEmailSentSuccessfully(results)) {
            storeMessageId(billing);
        }
    }

    /**
     * @description Sends the second email (Ascend Checkout Completed) as a reply to the first
     * @param billing Billing record
     * @param policyId Policy record ID
     */
    public static void sendCompletedEmail(AcctSeed__Billing__c billing, Id policyId) {
        ensureFirstEmailSent(billing, policyId);
        billing = refreshBillingRecord(billing.Id);

        EmailComponents components = getEmailComponents(TEMPLATE_COMPLETED);
        if (components == null) {
            return;
        }

        Messaging.SingleEmailMessage mail = createReplyEmail(
            components,
            policyId,
            billing.Ascend_First_Email_Message_Id__c
        );
        Messaging.sendEmail(new List<Messaging.SingleEmailMessage>{ mail });
    }

    /**
     * @description Sends the third email (Payment Successful) as a reply to the first
     * @param billing Billing record
     * @param policyId Policy record ID
     */
    public static void sendPaymentSuccessfulEmail(AcctSeed__Billing__c billing, Id policyId) {
        ensureFirstEmailSent(billing, policyId);
        billing = refreshBillingRecord(billing.Id);

        EmailComponents components = getEmailComponents(TEMPLATE_PAYMENT_SUCCESSFUL);
        if (components == null) {
            return;
        }

        Messaging.SingleEmailMessage mail = createReplyEmail(
            components,
            policyId,
            billing.Ascend_First_Email_Message_Id__c
        );
        Messaging.sendEmail(new List<Messaging.SingleEmailMessage>{ mail });
    }

    /**
     * @description Ensures first email is sent before sending reply emails
     * @param billing Billing record
     * @param policyId Policy record ID
     */
    private static void ensureFirstEmailSent(AcctSeed__Billing__c billing, Id policyId) {
        if (!billing.Ascend_First_Email_Sent__c || String.isBlank(billing.Ascend_First_Email_Message_Id__c)) {
            sendInitiatedEmail(billing, policyId);
        }
    }

    /**
     * @description Refreshes billing record from database
     * @param billingId Billing record ID
     * @return Refreshed billing record
     */
    private static AcctSeed__Billing__c refreshBillingRecord(Id billingId) {
        List<AcctSeed__Billing__c> billings = [
            SELECT Id, Ascend_First_Email_Message_Id__c, Ascend_First_Email_Sent__c
            FROM AcctSeed__Billing__c
            WHERE Id = :billingId
            LIMIT 1
        ];
        return billings.isEmpty() ? null : billings[0];
    }

    /**
     * @description Wrapper class for email components
     */
    private class EmailComponents {
        EmailTemplate template;
        Contact financeContact;
        OrgWideEmailAddress owea;
    }

    /**
     * @description Retrieves all email components (template, contact, org-wide email)
     * @param templateName Developer name of email template
     * @return EmailComponents object or null if any component is missing
     */
    private static EmailComponents getEmailComponents(String templateName) {
        EmailTemplate template = getEmailTemplate(templateName);
        Contact financeContact = getFinanceContact();
        OrgWideEmailAddress owea = getOrgWideEmailAddress();

        if (template == null || financeContact == null || owea == null) {
            return null;
        }

        EmailComponents components = new EmailComponents();
        components.template = template;
        components.financeContact = financeContact;
        components.owea = owea;
        return components;
    }

    /**
     * @description Gets email template by developer name
     * @param developerName Developer name of the email template
     * @return EmailTemplate or null if not found
     */
    private static EmailTemplate getEmailTemplate(String developerName) {
        List<EmailTemplate> templates = [
            SELECT Id, Subject, HtmlValue, Body
            FROM EmailTemplate
            WHERE DeveloperName = :developerName AND IsActive = TRUE
            LIMIT 1
        ];
        return templates.isEmpty() ? null : templates[0];
    }

    /**
     * @description Gets finance team contact
     * @return Finance team contact or null if not found
     */
    private static Contact getFinanceContact() {
        List<Contact> contacts = [
            SELECT Id, Email
            FROM Contact
            WHERE Email = :FINANCE_TEAM_EMAIL
            ORDER BY CreatedDate DESC
            LIMIT 1
        ];
        return contacts.isEmpty() ? null : contacts[0];
    }

    /**
     * @description Gets org-wide email address
     * @return Org-wide email address or null if not found
     */
    private static OrgWideEmailAddress getOrgWideEmailAddress() {
        List<OrgWideEmailAddress> oweas = [
            SELECT Id, Address
            FROM OrgWideEmailAddress
            WHERE Address = :SENDER_EMAIL
            LIMIT 1
        ];
        return oweas.isEmpty() ? null : oweas[0];
    }

    /**
     * @description Creates an email message
     * @param components Email components (template, contact, org-wide email)
     * @param whatId What ID for the email (billing or policy ID)
     * @return Configured email message
     */
    private static Messaging.SingleEmailMessage createEmailMessage(EmailComponents components, Id whatId) {
        Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
        mail.setTemplateId(components.template.Id);
        mail.setTargetObjectId(components.financeContact.Id);
        mail.setTreatTargetObjectAsRecipient(false);
        mail.setToAddresses(new List<String>{ components.financeContact.Email });
        mail.setWhatId(whatId);
        mail.setOrgWideEmailAddressId(components.owea.Id);
        mail.setSaveAsActivity(true);
        return mail;
    }

    /**
     * @description Creates a reply email message
     * @param components Email components (template, contact, org-wide email)
     * @param whatId What ID for the email (policy ID)
     * @param inReplyTo Message ID to reply to
     * @return Configured reply email message
     */
    private static Messaging.SingleEmailMessage createReplyEmail(
        EmailComponents components,
        Id whatId,
        String inReplyTo
    ) {
        Messaging.SingleEmailMessage mail = createEmailMessage(components, whatId);

        if (String.isNotBlank(inReplyTo)) {
            mail.setInReplyTo(inReplyTo);
        }

        String subject = components.template.Subject;
        if (String.isNotBlank(subject) && !subject.startsWith('Re: ')) {
            mail.setSubject('Re: ' + subject);
        }

        return mail;
    }

    /**
     * @description Checks if email was sent successfully
     * @param results Email send results
     * @return True if email was sent successfully
     */
    private static Boolean isEmailSentSuccessfully(Messaging.SendEmailResult[] results) {
        return results != null && !results.isEmpty() && results[0].isSuccess();
    }

    /**
     * @description Stores the Message-ID from the sent email
     * @param billing Billing record to update with Message-ID
     */
    private static void storeMessageId(AcctSeed__Billing__c billing) {
        List<EmailMessage> emailMessages = [
            SELECT MessageIdentifier
            FROM EmailMessage
            WHERE RelatedToId = :billing.Id AND CreatedDate >= :Datetime.now().addMinutes(-5)
            ORDER BY CreatedDate DESC
            LIMIT 1
        ];

        if (!emailMessages.isEmpty() && String.isNotBlank(emailMessages[0].MessageIdentifier)) {
            billing.Ascend_First_Email_Message_Id__c = emailMessages[0].MessageIdentifier;
            billing.Ascend_First_Email_Sent__c = true;
            update billing;
        }
    }
}
