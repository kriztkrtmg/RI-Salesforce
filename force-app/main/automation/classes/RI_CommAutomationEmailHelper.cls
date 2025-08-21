/**
 * @description Helper class for RI_CommAutomationScheduler
 *              Contains methods for email automation processing
 * @author AI Assistant
 */
@SuppressWarnings('PMD.ExcessiveParameterList')
public with sharing class RI_CommAutomationEmailHelper {
    /**
     * @description Processes email automation for a target record
     * @param targetRecord The target record
     * @param automation The automation configuration
     * @param orgWideEmailMap Map of org-wide email addresses
     * @param producerUserMap Map of producer users
     * @param accountManagerUserMap Map of account manager users
     * @param accountContactsMap Map of account IDs to their contacts
     * @return Boolean True if email was sent successfully, false otherwise
     */
    public static Boolean processEmailAutomation(
        sObject targetRecord,
        Communication_Automation__c automation,
        Map<String, Id> orgWideEmailMap,
        Map<Id, User> producerUserMap,
        Map<Id, User> accountManagerUserMap,
        Map<Id, List<Contact>> accountContactsMap
    ) {
        try {
            System.debug('Processing email automation for record: ' + targetRecord.Id);

            // Determine recipient based on automation configuration
            Id recipientId = RI_CommAutomationEmailHelperUtils.getEmailRecipient(
                targetRecord,
                automation.Email_Automations__r[0],
                automation,
                accountContactsMap
            ); // Assuming only one email automation for now

            if (recipientId == null) {
                System.debug('No valid recipient found for email automation: ' + automation.Email_Automations__r[0].Id);
                return false;
            }

            // Create email message
            Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
            email.setTemplateId(automation.Email_Automations__r[0].Email_Template__c);
            email.setTargetObjectId(recipientId);
            email.setSaveAsActivity(true);
            email.setWhatId(targetRecord.Id);

            // Set sender based on automation configuration
            Id orgWideEmailId = RI_CommAutomationEmailHelperUtils.setEmailSender(
                email,
                automation.Email_Automations__r[0],
                targetRecord,
                automation,
                orgWideEmailMap,
                producerUserMap,
                accountManagerUserMap
            );

            if (orgWideEmailId != null) {
                email.setOrgWideEmailAddressId(orgWideEmailId);
            }

            // Send email
            try {
                Messaging.sendEmail(new List<Messaging.SingleEmailMessage>{ email }, false);
                System.debug('Successfully sent email for record: ' + targetRecord.Id);
                return true;
            } catch (Exception e) {
                System.debug('Error sending email: ' + e.getMessage());
                Logger.Error('Error sending email: ' + e.getMessage());
                return false;
            }
        } catch (Exception e) {
            System.debug('Error in processEmailAutomation: ' + e.getMessage());
            System.debug('Exception: ' + e.getStackTraceString());
            Logger.Error('Error in processEmailAutomation: ' + e.getMessage());
            return false;
        }
    }
}
