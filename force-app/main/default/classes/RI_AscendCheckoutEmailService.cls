/**
 * @description Service class for handling Ascend Checkout email operations.
 *              Handles email template retrieval, email creation, and sending.
 *              Sends emails ONLY to the finance team, NOT to the running user.
 * @author Sumee
 * @date 2026-01-21
 */
@SuppressWarnings('PMD.ApexCRUDViolation')
public with sharing class RI_AscendCheckoutEmailService {
    private static final String FINANCE_TEAM_EMAIL = 'agency_finance@renegadeinsurance.com';
    private static final String SENDER_EMAIL = 'donotreply@renegadeinsurance.com';
    private static final String TEMPLATE_INITIATED = 'Ascend_Checkout_Task_Created';
    private static final String TEMPLATE_COMPLETED = 'Ascend_Checkout_Completed_Policy';
    private static final String TEMPLATE_PAYMENT_SUCCESSFUL = 'Payment_Successful_Policy';

    /**
     * @description Sends the Ascend Checkout Initiated email
     * @param billing Billing record
     * @param policyId Policy record ID (unused, kept for API compatibility)
     */
    public static void sendInitiatedEmail(AcctSeed__Billing__c billing, Id policyId) {
        sendEmail(TEMPLATE_INITIATED, billing.Id);
    }

    /**
     * @description Sends the Ascend Checkout Completed email
     * @param billing Billing record
     * @param policyId Policy record ID (unused, kept for API compatibility)
     */
    public static void sendCompletedEmail(AcctSeed__Billing__c billing, Id policyId) {
        sendEmail(TEMPLATE_COMPLETED, billing.Id);
    }

    /**
     * @description Sends the Payment Successful email
     * @param billing Billing record
     * @param policyId Policy record ID
     */
    public static void sendPaymentSuccessfulEmail(AcctSeed__Billing__c billing, Id policyId) {
        sendEmail(TEMPLATE_PAYMENT_SUCCESSFUL, policyId);
    }

    /**
     * @description Sends an email using the specified template
     * @param templateDeveloperName Developer name of the email template
     * @param whatId What ID for the email (billing or policy ID for merge fields)
     */
    private static void sendEmail(String templateDeveloperName, Id whatId) {
        EmailComponents components = getEmailComponents(templateDeveloperName);
        if (components == null) {
            return;
        }

        Messaging.SingleEmailMessage mail = createEmailMessage(components, whatId);
        Messaging.sendEmail(new List<Messaging.SingleEmailMessage>{ mail });
    }

    /**
     * @description Wrapper class for email components
     */
    private class EmailComponents {
        EmailTemplate template;
        OrgWideEmailAddress owea;
    }

    /**
     * @description Retrieves all email components (template, org-wide email)
     * @param templateName Developer name of email template
     * @return EmailComponents object or null if any component is missing
     */
    private static EmailComponents getEmailComponents(String templateName) {
        EmailTemplate template = getEmailTemplate(templateName);
        OrgWideEmailAddress owea = getOrgWideEmailAddress();

        if (template == null || owea == null) {
            return null;
        }

        EmailComponents components = new EmailComponents();
        components.template = template;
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
            SELECT Id
            FROM EmailTemplate
            WHERE DeveloperName = :developerName AND IsActive = TRUE
            LIMIT 1
        ];
        return templates.isEmpty() ? null : templates[0];
    }

    /**
     * @description Gets org-wide email address
     * @return Org-wide email address or null if not found
     */
    private static OrgWideEmailAddress getOrgWideEmailAddress() {
        List<OrgWideEmailAddress> oweas = [
            SELECT Id
            FROM OrgWideEmailAddress
            WHERE Address = :SENDER_EMAIL
            LIMIT 1
        ];
        return oweas.isEmpty() ? null : oweas[0];
    }

    /**
     * @description Creates an email message
     * @param components Email components (template, org-wide email)
     * @param whatId What ID for the email (billing or policy ID)
     * @return Configured email message
     */
    private static Messaging.SingleEmailMessage createEmailMessage(EmailComponents components, Id whatId) {
        Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
        mail.setTemplateId(components.template.Id);
        mail.setTargetObjectId(UserInfo.getUserId()); // Use current user for template merging
        mail.setTreatTargetObjectAsRecipient(false); // Don't send to current user
        mail.setToAddresses(new List<String>{ FINANCE_TEAM_EMAIL }); // Send only to finance team
        mail.setWhatId(whatId);
        mail.setOrgWideEmailAddressId(components.owea.Id);
        mail.setSaveAsActivity(true);
        return mail;
    }
}
