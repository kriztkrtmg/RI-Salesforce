public with sharing class RI_Outreach_EmailLinkToClient {
    private static final String EMAIL_TEMPLATE_NAME_OUTREACH = 'Outreach_Link_to_Client';
    private static final String EMAIL_TEMPLATE_NAME_AGENT_ONBOARDING = 'Agent_Onboarding_Form';

    public static void sendOutreach(List<Outreach__c> newOutreaches, List<Outreach__c> oldOutreaches) {
        Map<Id, Outreach__c> oldOutreachMap = new Map<Id, Outreach__c>(oldOutreaches);
        Set<Id> contactIds = new Set<Id>();
        List<Messaging.SingleEmailMessage> emailsToSend = new List<Messaging.SingleEmailMessage>();
        List<EmailTemplate> emailTemplates = [
            SELECT Id, DeveloperName
            FROM EmailTemplate
            WHERE DeveloperName IN (:EMAIL_TEMPLATE_NAME_OUTREACH, :EMAIL_TEMPLATE_NAME_AGENT_ONBOARDING)
        ];

        Map<String, EmailTemplate> emailTemplatesMap = new Map<String, EmailTemplate>();

        for (EmailTemplate emailTemplate : emailTemplates) {
            emailTemplatesMap.put(emailTemplate.DeveloperName, emailTemplate);
        }

        // Fetch Org-Wide Email Address for sender identity
        List<OrgWideEmailAddress> owea = [
            SELECT Id
            FROM OrgWideEmailAddress
            WHERE Address = 'donotreply@renegadeinsurance.com'
            LIMIT 1
        ];

        // Collect the unique owner IDs
        for (Outreach__c outreach : newOutreaches) {
            contactIds.add(outreach.Contact__c);
        }

        // Map owners to their email addresses
        Map<Id, Contact> contactMap = new Map<Id, Contact>([SELECT Id, Email FROM Contact WHERE Id IN :contactIds]);

        for (Outreach__c outreach : newOutreaches) {
            EmailTemplate emailTemplate;
            if (
                outreach.Status__c != 'SENT' ||
                oldOutreachMap.get(outreach.Id).Status__c != 'CREATED' ||
                String.isBlank(outreach.Outreach_URL__c) ||
                outreach.FlowType__c == 'RENEWAL_PREPARATION'
            ) {
                continue;
            }
            if (outreach.FlowType__c == 'AGENT_ACQUISITION') {
                emailTemplate = emailTemplatesMap.get(EMAIL_TEMPLATE_NAME_AGENT_ONBOARDING);
            } else {
                emailTemplate = emailTemplatesMap.get(EMAIL_TEMPLATE_NAME_OUTREACH);
            }

            Messaging.SingleEmailMessage email = createEmail(emailTemplate, outreach);
            // Set the Org-Wide Email Address if available
            if (null != owea && !owea.isEmpty()) {
                email.setOrgWideEmailAddressId(owea[0].Id);
            }
            // Set recipient's email address
            Contact contact = contactMap.get(outreach.Contact__c);
            email.setToAddresses(new List<String>{ contact.Email });
            emailsToSend.add(email);
        }
        if (!emailsToSend.isEmpty()) {
            sendEmails(emailsToSend);
        }
    }

    private static Messaging.SingleEmailMessage createEmail(EmailTemplate emailTemplate, Outreach__c outreach) {
        Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
        // Select the appropriate email template based on the condition
        email.setTemplateId(emailTemplate.Id);

        // Set email properties
        email.setSaveAsActivity(false);
        email.setUseSignature(false);
        email.setTargetObjectId(outreach.Contact__c);
        email.setWhatId(outreach.Id);
        return email;
    }

    private static void sendEmails(List<Messaging.SingleEmailMessage> emails) {
        List<Messaging.SendEmailResult> emailResults = Messaging.sendEmail(emails);
        for (Messaging.SendEmailResult result : emailResults) {
            if (result.isSuccess()) {
                continue;
            }
            Logger.error('Failed to send email notification: ' + result.getErrors()[0].getMessage());
            Logger.saveLog();
        }
    }
}
