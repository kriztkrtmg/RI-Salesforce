public with sharing class RI_Outreach_EmailLinkToClient {
    private static final String EMAIL_TEMPLATE_NAME = 'Outreach_Link_to_Client';

    public static void sendOutreach(List<Outreach__c> newOutreaches, List<Outreach__c> oldOutreaches) {
        Map<Id, Outreach__c> oldOutreachMap = new Map<Id, Outreach__c>(oldOutreaches);
        Set<Id> accountIds = new Set<Id>();
        List<Messaging.SingleEmailMessage> emailsToSend = new List<Messaging.SingleEmailMessage>();
        EmailTemplate emailTemplate = [SELECT Id FROM EmailTemplate WHERE DeveloperName = :EMAIL_TEMPLATE_NAME LIMIT 1];

        // Fetch Org-Wide Email Address for sender identity
        List<OrgWideEmailAddress> owea = [SELECT Id FROM OrgWideEmailAddress WHERE Address = 'donotreply@renegadeinsurance.com' LIMIT 1];

        // Collect the unique owner IDs
        for (Outreach__c outreach : newOutreaches) {
            accountIds.add(outreach.Account__c);
        }

        // Map owners to their email addresses
        Map<Id, Account> accountMap = new Map<Id, Account>([SELECT Id, VRNA__Email__c FROM Account WHERE Id IN :accountIds]);

        for (Outreach__c outreach : newOutreaches) {
            if (outreach.Status__c != 'SENT' || oldOutreachMap.get(outreach.Id).Status__c != 'CREATED' || String.isBlank(outreach.Outreach_URL__c)) {
                continue;
            }

            Messaging.SingleEmailMessage email = createEmail(emailTemplate, outreach);
            // Set the Org-Wide Email Address if available
            if (null != owea && !owea.isEmpty()) {
                email.setOrgWideEmailAddressId(owea[0].Id);
            }
            // Set recipient's email address
            Account account = accountMap.get(outreach.Account__c);
            email.setToAddresses(new String[]{account.VRNA__Email__c});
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
