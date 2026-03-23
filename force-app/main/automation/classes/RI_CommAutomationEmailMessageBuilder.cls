/**
 * @description Helper class for building email messages in automation
 *              Handles email message preparation and dual merge process
 * @author Renegade
 * @date 2025
 */
public with sharing class RI_CommAutomationEmailMessageBuilder {
    /** Wrapper to return message plus reason when no email is built (for per-record RI_Log__c). */
    public class EmailMessageResult {
        public Messaging.SingleEmailMessage message;
        public String noEmailReason;

        public EmailMessageResult(Messaging.SingleEmailMessage msg, String reason) {
            this.message = msg;
            this.noEmailReason = reason;
        }
    }

    /**
     * @description Prepares email message and returns reason when null (for per-record logging).
     */
    @SuppressWarnings('PMD.ExcessiveParameterList')
    public static EmailMessageResult prepareEmailMessageWithReason(
        sObject targetRecord,
        Communication_Automation__c automation,
        Map<String, Id> orgWideEmailMap,
        Map<Id, User> producerUserMap,
        Map<Id, User> accountManagerUserMap,
        Map<Id, List<Contact>> accountContactsMap,
        Map<String, Object> bulkData
    ) {
        try {
            if (!isValidAutomation(automation)) {
                return new EmailMessageResult(null, 'No email automation configured');
            }
            Id recipientId = getEmailRecipient(targetRecord, automation, accountContactsMap);
            if (recipientId == null) {
                Logger.warn('No recipient found for email automation');
                return new EmailMessageResult(null, 'No recipient found');
            }
            EmailTemplate emailTemplate = getEmailTemplate(bulkData, automation);
            if (emailTemplate == null) {
                return new EmailMessageResult(null, 'Email template not found');
            }
            Messaging.SingleEmailMessage emailMessage = new Messaging.SingleEmailMessage();
            emailMessage.setHtmlBody(emailTemplate.HtmlValue);
            emailMessage.setSubject(emailTemplate.Subject);
            if (emailTemplate.TemplateType == 'custom') {
                emailMessage = applyCustomMerge(emailMessage, targetRecord, bulkData, automation);
            } else {
                emailMessage.setTemplateId(emailTemplate.Id);
            }
            setOrgWideEmailAddress(
                emailMessage,
                orgWideEmailMap,
                automation,
                targetRecord,
                producerUserMap,
                accountManagerUserMap
            );
            emailMessage.setTargetObjectId(recipientId);
            emailMessage.setWhatId(targetRecord.Id);
            if (recipientId.getSObjectType() != User.sObjectType) {
                emailMessage.setSaveAsActivity(true);
            } else {
                emailMessage.setSaveAsActivity(false);
            }
            return new EmailMessageResult(emailMessage, null);
        } catch (Exception e) {
            Logger.error('Error in prepareEmailMessageWithReason: ' + e.getMessage(), e);
            return new EmailMessageResult(null, 'Error: ' + e.getMessage());
        }
    }

    /**
     * @description Prepares email message for a target record with dual merge process (without sending)
     * @param targetRecord The target record
     * @param automation The automation configuration
     * @param orgWideEmailMap Map of org-wide email addresses
     * @param producerUserMap Map of producer users
     * @param accountManagerUserMap Map of account manager users
     * @param accountContactsMap Map of account IDs to their contacts
     * @param bulkData Map containing all related SObject data for custom merge
     * @return Messaging.SingleEmailMessage The prepared email message, or null if preparation failed
     */
    @SuppressWarnings('PMD.ExcessiveParameterList')
    public static Messaging.SingleEmailMessage prepareEmailMessageWithDualMerge(
        sObject targetRecord,
        Communication_Automation__c automation,
        Map<String, Id> orgWideEmailMap,
        Map<Id, User> producerUserMap,
        Map<Id, User> accountManagerUserMap,
        Map<Id, List<Contact>> accountContactsMap,
        Map<String, Object> bulkData
    ) {
        try {
            Logger.info('Starting prepareEmailMessageWithDualMerge for target record: ' + targetRecord.Id);

            // Validate automation configuration
            if (!isValidAutomation(automation)) {
                return null;
            }

            // Get recipient
            Id recipientId = getEmailRecipient(targetRecord, automation, accountContactsMap);
            if (recipientId == null) {
                Logger.warn('No recipient found for email automation');
                return null;
            }

            // Get email template
            EmailTemplate emailTemplate = getEmailTemplate(bulkData, automation);
            if (emailTemplate == null) {
                return null;
            }

            Messaging.SingleEmailMessage emailMessage = new Messaging.SingleEmailMessage();
            emailMessage.setHtmlBody(emailTemplate.HtmlValue);
            emailMessage.setSubject(emailTemplate.Subject);
            // Check if this is a custom template that needs custom merge
            if (emailTemplate.TemplateType == 'custom') {
                emailMessage = applyCustomMerge(emailMessage, targetRecord, bulkData, automation);
            } else {
                emailMessage.setTemplateId(emailTemplate.Id);
            }

            // Set org-wide email address
            setOrgWideEmailAddress(
                emailMessage,
                orgWideEmailMap,
                automation,
                targetRecord,
                producerUserMap,
                accountManagerUserMap
            );

            // Only set target object ID if this is a new email (custom merge succeeded)
            emailMessage.setTargetObjectId(recipientId);
            emailMessage.setWhatId(targetRecord.Id);

            // Activities can only be saved when sending to Contact or Lead
            if (recipientId.getSObjectType() != User.sObjectType) {
                emailMessage.setSaveAsActivity(true);
            } else {
                emailMessage.setSaveAsActivity(false);
            }

            return emailMessage;
        } catch (Exception e) {
            Logger.error('Error in prepareEmailMessageWithDualMerge: ' + e.getMessage(), e);
            return null;
        }
    }

    /**
     * @description Validates automation configuration
     * @param automation The automation configuration
     * @return Boolean True if valid
     */
    private static Boolean isValidAutomation(Communication_Automation__c automation) {
        Logger.info(
            'Automation has Email_Automations__r: ' +
            (automation.Email_Automations__r != null
                ? 'Yes, ' + automation.Email_Automations__r.size() + ' items'
                : 'No')
        );

        if (automation.Email_Automations__r == null || automation.Email_Automations__r.isEmpty()) {
            Logger.info('No email automations configured');
            return false;
        }

        return true;
    }

    /**
     * @description Gets email recipient for the automation
     * @param targetRecord The target record
     * @param automation The automation configuration
     * @param accountContactsMap Map of account IDs to their contacts
     * @return Id The recipient ID
     */
    private static Id getEmailRecipient(
        sObject targetRecord,
        Communication_Automation__c automation,
        Map<Id, List<Contact>> accountContactsMap
    ) {
        Logger.info(
            'Getting email recipient for automation with ' +
                automation.Email_Automations__r.size() +
                ' email automations'
        );

        Id recipientId = RI_CommAutomationEmailHelperUtils.getEmailRecipient(
            targetRecord,
            automation.Email_Automations__r[0],
            automation,
            accountContactsMap
        );

        Logger.info('Recipient ID determined: ' + recipientId);

        if (recipientId == null) {
            Logger.info('No recipient found for email automation');
        }

        return recipientId;
    }

    /**
     * @description Gets email template from bulk data
     * @param bulkData Map containing all related SObject data
     * @param automation The automation configuration
     * @return EmailTemplate The email template
     */
    private static EmailTemplate getEmailTemplate(
        Map<String, Object> bulkData,
        Communication_Automation__c automation
    ) {
        Map<Id, EmailTemplate> emailTemplateMap = (Map<Id, EmailTemplate>) bulkData.get('emailTemplateMap');
        EmailTemplate emailTemplate = null;

        if (emailTemplateMap != null && !emailTemplateMap.isEmpty()) {
            Id templateId = automation.Email_Automations__r[0].Email_Template__c;
            emailTemplate = emailTemplateMap.get(templateId);
        }

        if (emailTemplate == null) {
            Logger.warn('Email template not found in bulk data');
            return null;
        }

        Logger.info('Using email template: ' + emailTemplate.Name);
        return emailTemplate;
    }

    /**
     * @description Applies custom merge to email message (only for custom templates)
     * @param emailMessage The Salesforce merged email
     * @param targetRecord The target record
     * @param bulkData Map containing all related SObject data
     * @param automation The automation configuration
     * @return Messaging.SingleEmailMessage The final email message
     */
    @SuppressWarnings('PMD.ExcessiveParameterList')
    private static Messaging.SingleEmailMessage applyCustomMerge(
        Messaging.SingleEmailMessage emailMessage,
        sObject targetRecord,
        Map<String, Object> bulkData,
        Communication_Automation__c automation
    ) {
        // Check if bulkData is null
        if (bulkData == null) {
            Logger.warn('bulkData is null, cannot apply custom merge');
            return emailMessage;
        }

        Map<String, Object> recipientRecordsMap;

        Map<Id, Map<String, Object>> recipientRecordsByRecordId = (Map<Id, Map<String, Object>>) bulkData.get(
            'recipientRecordsByRecordId'
        );
        if (recipientRecordsByRecordId != null && targetRecord != null && targetRecord.get('Id') != null) {
            recipientRecordsMap = recipientRecordsByRecordId.get((Id) targetRecord.get('Id'));
        }

        if (recipientRecordsMap == null || recipientRecordsMap.isEmpty()) {
            Logger.warn('No recipient records found for custom merge');
            return emailMessage;
        }

        // Apply custom merge using RI_FieldMerger
        String originalBody = emailMessage.getHtmlBody();
        String originalSubject = emailMessage.getSubject();

        Logger.info('Original body length: ' + (originalBody != null ? String.valueOf(originalBody.length()) : 'null'));
        Logger.info('Original subject: ' + originalSubject);

        String customMergedBody = applyFieldMerger(originalBody, recipientRecordsMap, targetRecord);
        String customMergedSubject = applyFieldMerger(originalSubject, recipientRecordsMap, targetRecord);

        Logger.info('Merged subject: ' + customMergedSubject);

        // Create final email message
        emailMessage.setSubject(customMergedSubject);
        emailMessage.setHtmlBody(customMergedBody);

        Logger.info('Applied custom merge to email message');
        return emailMessage;
    }

    /**
     * @description Applies field merger to content
     * @param content The content to merge
     * @param recipientRecordsMap Map of recipient records
     * @param targetRecord The target record
     * @return String The merged content
     */
    @SuppressWarnings('PMD.ExcessiveParameterList')
    private static String applyFieldMerger(
        String content,
        Map<String, Object> recipientRecordsMap,
        sObject targetRecord
    ) {
        if (String.isBlank(content)) {
            return content;
        }

        Contact recipientContact = (Contact) recipientRecordsMap.get('recipientContact');
        User recipientUser = (User) recipientRecordsMap.get('recipientUser');

        Logger.info('Merging template with recipient contact: ' + recipientContact);
        Logger.info('Merging template with recipient user: ' + recipientUser);
        Logger.info('Merging template with target record: ' + targetRecord);

        // Handle different target record types
        VRNA__Policy__c policyRecord = null;
        Account accountRecord = null;

        if (targetRecord.getSObjectType() == VRNA__Policy__c.sObjectType) {
            policyRecord = (VRNA__Policy__c) targetRecord;
            // Don't extract standalone Account from Policy - all Account fields come through Policy relationship
            // e.g., [!VRNA__Policy__c.VRNA__Account__r.Name] instead of [!Account.Name]
        } else if (targetRecord.getSObjectType() == Account.sObjectType) {
            accountRecord = (Account) targetRecord;
        }

        return RI_FieldMerger.mergeTemplate(content, recipientContact, recipientUser, policyRecord, accountRecord);
    }

    /**
     * @description Sets org-wide email address on email message
     * @param email The email message
     * @param orgWideEmailMap Map of org-wide email addresses
     * @param automation The automation configuration
     * @param targetRecord The target record (needed for sender selection)
     * @param producerUserMap Map of producer users (needed for PrimaryProducer sender)
     * @param accountManagerUserMap Map of account manager users (needed for AccountManager sender)
     */
    @SuppressWarnings('PMD.ExcessiveParameterList')
    private static void setOrgWideEmailAddress(
        Messaging.SingleEmailMessage email,
        Map<String, Id> orgWideEmailMap,
        Communication_Automation__c automation,
        sObject targetRecord,
        Map<Id, User> producerUserMap,
        Map<Id, User> accountManagerUserMap
    ) {
        String senderType = automation.Email_Automations__r[0].Sender_Type__c;
        Logger.info('Sender Type (Config): ' + senderType);

        // Use the existing helper method to set email sender
        Id orgWideEmailId = RI_CommAutomationEmailHelperUtils.setEmailSender(
            email,
            automation.Email_Automations__r[0],
            targetRecord, // Now passing the actual target record
            automation,
            orgWideEmailMap,
            producerUserMap, // Now passing the actual producer user map
            accountManagerUserMap // Now passing the actual account manager user map
        );

        if (orgWideEmailId != null) {
            email.setOrgWideEmailAddressId(orgWideEmailId);
            Logger.info('Org-Wide Email Address ID: ' + orgWideEmailId);
        } else {
            Logger.warn('No org-wide email address set for sender');
        }
    }
}
