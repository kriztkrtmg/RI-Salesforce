/**
 * @description Helper class for building email messages in automation
 *              Handles email message preparation and dual merge process
 * @author Renegade
 */
public with sharing class RI_CommAutomationEmailMessageBuilder {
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
                return null;
            }

            // Get email template
            EmailTemplate emailTemplate = getEmailTemplate(bulkData, automation);
            if (emailTemplate == null) {
                return null;
            }

            // Create email message with Salesforce merge
            Messaging.SingleEmailMessage sfEmail = createSalesforceMergedEmail(
                targetRecord,
                emailTemplate,
                recipientId,
                automation
            );

            // Apply custom merge
            Messaging.SingleEmailMessage finalEmail = applyCustomMerge(sfEmail, targetRecord, bulkData, automation);

            // Set org-wide email address
            setOrgWideEmailAddress(finalEmail, orgWideEmailMap, automation);

            // Only set target object ID if this is a new email (custom merge succeeded)
            // If custom merge failed, sfEmail already has the recipient set
            if (finalEmail != sfEmail) {
                finalEmail.setTargetObjectId(recipientId);
                finalEmail.setWhatId(targetRecord.Id);
            }

            return finalEmail;
        } catch (Exception e) {
            Logger.Error('Error in prepareEmailMessageWithDualMerge: ' + e.getMessage());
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
     * @description Creates email message with Salesforce merge
     * @param targetRecord The target record
     * @param emailTemplate The email template
     * @param recipientId The recipient ID
     * @param automation The automation configuration
     * @return Messaging.SingleEmailMessage The email message
     */
    @SuppressWarnings('PMD.ExcessiveParameterList')
    private static Messaging.SingleEmailMessage createSalesforceMergedEmail(
        sObject targetRecord,
        EmailTemplate emailTemplate,
        Id recipientId,
        Communication_Automation__c automation
    ) {
        Messaging.SingleEmailMessage sfEmail = new Messaging.SingleEmailMessage();
        sfEmail.setTemplateId(emailTemplate.Id);
        sfEmail.setTargetObjectId(recipientId);
        sfEmail.setWhatId(targetRecord.Id);
        sfEmail.setSaveAsActivity(false);

        // Manually merge the template content
        sfEmail.setSubject(emailTemplate.Subject);
        sfEmail.setHtmlBody(emailTemplate.HtmlValue);
        sfEmail.setPlainTextBody(emailTemplate.Body);

        Logger.info('Created Salesforce merged email for recipient: ' + recipientId);
        return sfEmail;
    }

    /**
     * @description Applies custom merge to email message
     * @param sfEmail The Salesforce merged email
     * @param targetRecord The target record
     * @param bulkData Map containing all related SObject data
     * @param automation The automation configuration
     * @return Messaging.SingleEmailMessage The final email message
     */
    @SuppressWarnings('PMD.ExcessiveParameterList')
    private static Messaging.SingleEmailMessage applyCustomMerge(
        Messaging.SingleEmailMessage sfEmail,
        sObject targetRecord,
        Map<String, Object> bulkData,
        Communication_Automation__c automation
    ) {
        // Get recipient records for custom merge
        Map<String, Object> recipientRecordsMap = (Map<String, Object>) bulkData.get('recipientRecordsMap');

        if (recipientRecordsMap == null || recipientRecordsMap.isEmpty()) {
            Logger.warn('No recipient records found for custom merge');
            return sfEmail;
        }

        // Apply custom merge using RI_FieldMerger
        String originalBody = sfEmail.getHtmlBody();
        String originalSubject = sfEmail.getSubject();

        Logger.info('Original body length: ' + (originalBody != null ? String.valueOf(originalBody.length()) : 'null'));
        Logger.info('Original subject: ' + originalSubject);

        String customMergedBody = applyFieldMerger(originalBody, recipientRecordsMap, targetRecord);
        String customMergedSubject = applyFieldMerger(originalSubject, recipientRecordsMap, targetRecord);

        Logger.info(
            'Merged body length: ' + (customMergedBody != null ? String.valueOf(customMergedBody.length()) : 'null')
        );
        Logger.info('Merged subject: ' + customMergedSubject);

        // Create final email message
        Messaging.SingleEmailMessage finalEmail = new Messaging.SingleEmailMessage();

        // Set email content
        finalEmail.setSubject(customMergedSubject);
        finalEmail.setHtmlBody(customMergedBody);
        finalEmail.setSaveAsActivity(true);

        Logger.info('Applied custom merge to email message');
        return finalEmail;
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

        return RI_FieldMerger.mergeTemplate(
            content,
            recipientContact,
            recipientUser,
            (VRNA__Policy__c) targetRecord,
            (Account) targetRecord.getSObject('VRNA__Account__r')
        );
    }

    /**
     * @description Sets org-wide email address on email message
     * @param email The email message
     * @param orgWideEmailMap Map of org-wide email addresses
     * @param automation The automation configuration
     */
    @SuppressWarnings('PMD.ExcessiveParameterList')
    private static void setOrgWideEmailAddress(
        Messaging.SingleEmailMessage email,
        Map<String, Id> orgWideEmailMap,
        Communication_Automation__c automation
    ) {
        // Use the existing helper method to set email sender
        Id orgWideEmailId = RI_CommAutomationEmailHelperUtils.setEmailSender(
            email,
            automation.Email_Automations__r[0],
            null, // targetRecord not needed for this operation
            automation,
            orgWideEmailMap,
            null, // producerUserMap not needed for this operation
            null // accountManagerUserMap not needed for this operation
        );

        if (orgWideEmailId != null) {
            email.setOrgWideEmailAddressId(orgWideEmailId);
            Logger.info('Set org-wide email address ID: ' + orgWideEmailId);
        }
    }
}
