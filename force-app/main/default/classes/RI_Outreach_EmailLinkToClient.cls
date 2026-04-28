/**
 * @description Sends the outreach emails
 * @author Ranjan
 * @date 2025-07-02
 */
public with sharing class RI_Outreach_EmailLinkToClient {
    private static final String EMAIL_TEMPLATE_NAME_OUTREACH = 'Outreach_Link_to_Client';
    private static final String EMAIL_TEMPLATE_NAME_AGENT_ONBOARDING = 'Agent_Onboarding_Form';
    private static final String EMAIL_TEMPLATE_NAME_RENEWAL_PREPARATION_PL = 'Renewal_Preparation_Email_PL';
    private static final String EMAIL_TEMPLATE_NAME_RENEWAL_PREPARATION_CL = 'Renewal_Preparation_Email_CL';

    private static Map<String, EmailTemplate> emailTemplatesMap = getEmailTemplatesMap();
    private static OrgWideEmailAddress owea = getOwea();

    /**
     * @description Sends the outreach emails
     * @param newOutreaches The list of new outreach records
     * @param oldOutreaches The list of old outreach records
     */
    public static void sendOutreach(List<Outreach__c> newOutreaches, List<Outreach__c> oldOutreaches) {
        Map<Id, Outreach__c> oldOutreachMap = new Map<Id, Outreach__c>(oldOutreaches);
        Map<Id, Contact> contactMap = getContactMap(newOutreaches);

        List<Messaging.SingleEmailMessage> emailsToSend = new List<Messaging.SingleEmailMessage>();
        emailsToSend = getEmailsToSend(newOutreaches, oldOutreachMap, contactMap);
        if (!emailsToSend.isEmpty()) {
            sendEmails(emailsToSend);
        }

        RI_OutreachLinkToPolicy.updatePolicyWithRenewalPreparationStatus(newOutreaches);
    }

    private static Map<String, EmailTemplate> getEmailTemplatesMap() {
        if (Schema.sObjectType.EmailTemplate.isAccessible()) {
            Map<String, EmailTemplate> emailTemplateMap = new Map<String, EmailTemplate>();
            for (EmailTemplate emailTemplate : [
                SELECT Id, DeveloperName
                FROM EmailTemplate
                WHERE
                    DeveloperName IN (
                        :EMAIL_TEMPLATE_NAME_OUTREACH,
                        :EMAIL_TEMPLATE_NAME_AGENT_ONBOARDING,
                        :EMAIL_TEMPLATE_NAME_RENEWAL_PREPARATION_PL,
                        :EMAIL_TEMPLATE_NAME_RENEWAL_PREPARATION_CL
                    )
            ]) {
                emailTemplateMap.put(emailTemplate.DeveloperName, emailTemplate);
            }
            return emailTemplateMap;
        }
        return new Map<String, EmailTemplate>();
    }

    private static OrgWideEmailAddress getOwea() {
        List<OrgWideEmailAddress> listOwea = [
            SELECT Id
            FROM OrgWideEmailAddress
            WHERE Address = 'donotreply@renegadeinsurance.com'
            LIMIT 1
        ];
        return listOwea.isEmpty() ? null : listOwea[0];
    }

    private static Map<Id, Contact> getContactMap(List<Outreach__c> newOutreaches) {
        Set<Id> contactIds = new Set<Id>();
        Map<Id, Contact> contactMap = new Map<Id, Contact>();

        for (Outreach__c outreach : newOutreaches) {
            contactIds.add(outreach.Contact__c);
        }

        if (Schema.sObjectType.Contact.isAccessible()) {
            contactMap = new Map<Id, Contact>([SELECT Id, Email FROM Contact WHERE Id IN :contactIds]);
        }
        return contactMap;
    }

    private static List<Messaging.SingleEmailMessage> getEmailsToSend(
        List<Outreach__c> newOutreaches,
        Map<Id, Outreach__c> oldOutreachMap,
        Map<Id, Contact> contactMap
    ) {
        List<Messaging.SingleEmailMessage> emailsToSend = new List<Messaging.SingleEmailMessage>();
        Set<Id> platformPolicyIds = getPlatformBranchPolicyIds(newOutreaches);

        for (Outreach__c outreach : newOutreaches) {
            if (!isEligibleForEmail(outreach, oldOutreachMap.get(outreach.Id), platformPolicyIds)) {
                continue;
            }

            EmailTemplate emailTemplate = resolveEmailTemplate(outreach);
            if (emailTemplate == null) {
                continue;
            }

            Messaging.SingleEmailMessage email = createEmail(emailTemplate, outreach);

            if (owea != null) {
                email.setOrgWideEmailAddressId(owea.Id);
            }

            Contact contact = contactMap.get(outreach.Contact__c);
            if (contact != null && !String.isBlank(contact.Email)) {
                email.setToAddresses(new List<String>{ contact.Email });
                emailsToSend.add(email);
            }
        }

        return emailsToSend;
    }

    private static Boolean isEligibleForEmail(
        Outreach__c outreach,
        Outreach__c oldOutreach,
        Set<Id> platformPolicyIds
    ) {
        if (outreach == null || oldOutreach == null) {
            return false;
        }
        if (outreach.Status__c != 'SENT') {
            return false;
        }
        if (oldOutreach.Status__c != 'CREATED') {
            return false;
        }

        if (outreach.FlowType__c == 'RENEWAL_PREPARATION') {
            if (platformPolicyIds.contains(outreach.Policy__c)) {
                return false;
            }
            if (outreach.Outreach_URL__c != oldOutreach.Outreach_URL__c) {
                return getRenewalPreparationStatus(outreach.Policy__c) == 'AGENT_SUBMITTED';
            }
            return false;
        }

        return !String.isBlank(outreach.Outreach_URL__c);
    }

    private static Set<Id> getPlatformBranchPolicyIds(List<Outreach__c> outreaches) {
        Set<Id> policyIds = new Set<Id>();
        for (Outreach__c outreach : outreaches) {
            if (outreach.FlowType__c == 'RENEWAL_PREPARATION' && outreach.Policy__c != null) {
                policyIds.add(outreach.Policy__c);
            }
        }
        Set<Id> platformIds = new Set<Id>();
        if (!policyIds.isEmpty() && Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
            for (VRNA__Policy__c policy : [
                SELECT Id
                FROM VRNA__Policy__c
                WHERE Id IN :policyIds AND VRNA__Agency__c = 'Renegade Insurance LLC'
            ]) {
                platformIds.add(policy.Id);
            }
        }
        return platformIds;
    }

    private static EmailTemplate resolveEmailTemplate(Outreach__c newOutreach) {
        if (newOutreach.FlowType__c == 'RENEWAL_PREPARATION') {
            String templateName = (newOutreach.Insurance_Type__c == 'Personal')
                ? EMAIL_TEMPLATE_NAME_RENEWAL_PREPARATION_PL
                : EMAIL_TEMPLATE_NAME_RENEWAL_PREPARATION_CL;
            return emailTemplatesMap.get(templateName);
        }

        return emailTemplatesMap.get(
            newOutreach.FlowType__c == 'AGENT_ACQUISITION'
                ? EMAIL_TEMPLATE_NAME_AGENT_ONBOARDING
                : EMAIL_TEMPLATE_NAME_OUTREACH
        );
    }

    /**
     * @description Gets the renewal preparation status
     * @param policyId The ID of the policy
     * @return The renewal preparation status
     */
    private static String getRenewalPreparationStatus(Id policyId) {
        if (Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
            try {
                return [SELECT Id, Renewal_Preparation_Status__c FROM VRNA__Policy__c WHERE Id = :policyId LIMIT 1]
                .Renewal_Preparation_Status__c;
            } catch (Exception e) {
                Logger.error('Error getting renewal preparation status: ' + e.getMessage());
                Logger.saveLog();
            }
        }
        return null;
    }

    /**
     * @description Creates an email message
     * @param emailTemplate The email template to use
     * @param outreach The outreach record
     * @return The email message
     */
    private static Messaging.SingleEmailMessage createEmail(EmailTemplate emailTemplate, Outreach__c outreach) {
        Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
        email.setTemplateId(emailTemplate.Id);
        email.setSaveAsActivity(true);
        email.setUseSignature(false);
        email.setTargetObjectId(outreach.Contact__c);
        // Template relatedToType is Outreach__c; whatId must be Outreach so merge fields (Account__r, Owner, Product_Type__c, etc.) resolve
        email.setWhatId(outreach.Id);
        return email;
    }

    /**
     * @description Sends the emails
     * @param emails The list of emails to send
     */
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

    /**
     * @description Sends a reminder email for an outreach using the same template and link (Outreach_Link_to_Client). For FlowType OUTREACH only.
     *              Tracked via email activities (Task); no custom fields.
     * @param outreachId The outreach record Id
     */
    @AuraEnabled
    public static void sendReminderEmail(Id outreachId) {
        if (outreachId == null) {
            throw new AuraHandledException('Outreach Id is required.');
        }
        List<Outreach__c> outreachList = [
            SELECT Id, Contact__c, Policy__c, FlowType__c, Outreach_URL__c
            FROM Outreach__c
            WHERE Id = :outreachId
            LIMIT 1
        ];
        if (outreachList.isEmpty()) {
            throw new AuraHandledException('Outreach not found.');
        }
        Outreach__c outreach = outreachList[0];
        if (outreach.FlowType__c != 'OUTREACH') {
            throw new AuraHandledException('Reminder is only supported for intake form outreach.');
        }
        if (String.isBlank(outreach.Outreach_URL__c)) {
            throw new AuraHandledException('Outreach link is not available yet.');
        }
        if (outreach.Contact__c == null) {
            throw new AuraHandledException('No contact associated with this outreach.');
        }
        EmailTemplate template = emailTemplatesMap.get(EMAIL_TEMPLATE_NAME_OUTREACH);
        if (template == null) {
            throw new AuraHandledException('Email template not found.');
        }
        List<Contact> contacts = [
            SELECT Id, Email
            FROM Contact
            WHERE Id = :outreach.Contact__c AND Email != NULL
            LIMIT 1
        ];
        if (contacts.isEmpty()) {
            throw new AuraHandledException('Contact has no email address.');
        }
        Messaging.SingleEmailMessage email = createEmail(template, outreach);
        if (owea != null) {
            email.setOrgWideEmailAddressId(owea.Id);
        }
        email.setToAddresses(new List<String>{ contacts[0].Email });
        sendEmails(new List<Messaging.SingleEmailMessage>{ email });
    }
}
