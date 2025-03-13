/**
 * @description       : Batch for sending Phone Outage email to active customers
 * @author            : Arijeet
 * @last modified on  : 03-13-2025
**/
public class RI_SendServiceOutageNotification implements Database.Batchable<sObject>, Database.Stateful {
    private String query;
    private Integer emailsSent = 0;
    
    // Constructor to initialize query
    public RI_SendServiceOutageNotification() {
        this.query = 'SELECT Id, Name, VRNA__Email__c ' +
                     'FROM Account ' +
                     'WHERE Id IN ( ' +
                     '    SELECT VRNA__Account__c ' +
                     '    FROM VRNA__Policy__c ' +
                     '    WHERE VRNA__Effective_Date__c <= TODAY ' +
                     '      AND VRNA__Expiration_Date__c >= TODAY ' +
                     '      AND VRNA__Status__c IN (\'New\',\'Renewal\',\'Pending Cancellation\') ' +
                     '      AND CCV_Policy__c = false ' +
                     ') ' +
                     'AND Automated_Insured_Communication__c = true ' +
                     'AND recordType.Name IN (\'Individual Account - Customer\', \'Business Account - Customer\') ' +
                     'AND VRNA__Email__c <> \'\' ' +
                     'AND (NOT VRNA__Email__c LIKE \'%yopmail.com\') ' +
                     'AND (NOT VRNA__Email__c LIKE \'%test.com\') ' +
                     'AND Branch__c = \'Platform\'' +
                     'AND Phone_Outage_Notification_Sent__c = false ';
    }
    
    public Database.QueryLocator start(Database.BatchableContext context) {
        return Database.getQueryLocator(query);
    }
    
    public void execute(Database.BatchableContext context, List<Account> scope) {
        List<Messaging.SingleEmailMessage> emailsToSend = new List<Messaging.SingleEmailMessage>();
        List<Account> accountsToUpdate = new List<Account>();
        
        // Collect Account Ids for processing
        List<Id> accountIds = new List<Id>();
        for (Account acc : scope) {
            accountIds.add(acc.Id);
        }
        System.debug('Sending phone outage email to ' + accountIds.size() + ' accounts');
        
        // Query EmailTemplate once
        EmailTemplate emailTemplate;
        try {
            emailTemplate = [SELECT Id 
                             FROM EmailTemplate 
                             WHERE DeveloperName = 'Service_Phone_Outage_Email' 
                             AND IsActive = true 
                             LIMIT 1];
            System.debug('Found the emailTemplate: ' + emailTemplate.Id);
        } catch (Exception e) {
            System.debug('Error finding template: ' + e.getMessage());
            return; // Exit if template not found
        }
        
        // Query OrgWideEmailAddress once
        OrgWideEmailAddress sender;
        try {
            sender = [SELECT Id, Address 
                      FROM OrgWideEmailAddress 
                      WHERE Address = 'donotreply@renegadeinsurance.com' 
                      AND IsVerified = true 
                      LIMIT 1];
            System.debug('Found the sender: ' + sender.Address);
        } catch (Exception e) {
            System.debug('Error finding org-wide email address: ' + e.getMessage());
            return; // Exit if org-wide email not found
        }
        
        // Query all related Contacts in one query
        Map<Id, Contact> accountToContactMap = new Map<Id, Contact>();
        for(Contact c : [SELECT Id, Email, AccountId 
                        FROM Contact 
                        WHERE AccountId IN :accountIds 
                        AND Email != null
                        ORDER BY CreatedDate ASC]) {
            // Use the first (primary or oldest) contact per account
            if(!accountToContactMap.containsKey(c.AccountId)) {
                accountToContactMap.put(c.AccountId, c);
            }
        }
        System.debug('sending outage email to' + accountToContactMap.keySet().size() + ' contacts');
        
        // For accounts without contacts, we'll use the account's email directly
        List<Messaging.SingleEmailMessage> directEmailsToSend = new List<Messaging.SingleEmailMessage>();
        
        // Process accounts
        for (Account acc : scope) {
            // Check if we have a contact for the account
            if (accountToContactMap.containsKey(acc.Id)) {
                Contact receiver = accountToContactMap.get(acc.Id);
                
                // Prepare email message with template
                Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
                email.setTemplateId(emailTemplate.Id);
                email.setTargetObjectId(receiver.Id); // Send to contact
                email.setReplyTo(sender.Address);
                email.setSaveAsActivity(true);
                email.setWhatId(acc.Id); // Related to account
                email.setOrgWideEmailAddressId(sender.Id);
                
                emailsToSend.add(email);
                acc.Phone_Outage_Notification_Sent__c = true; // Uncomment if you have this field
                accountsToUpdate.add(acc);
            } 
            
            // If no contact but account has email
            // else if (acc.VRNA__Email__c != null && acc.VRNA__Email__c.trim() != '') {
            //     // Create a direct email to the account's email address
            //     Messaging.SingleEmailMessage directEmail = new Messaging.SingleEmailMessage();
            //     directEmail.setToAddresses(new String[] { acc.VRNA__Email__c });
            //     directEmail.setReplyTo(sender.Address);
            //     directEmail.setOrgWideEmailAddressId(sender.Id);
            //     directEmail.setSaveAsActivity(false); // Cannot save as activity without a recipient Id
            //     directEmail.setSubject('Important: Temporary Phone Number Change');
                
            //     // Need to build the email body manually since we can't use a template without a recipient
            //     String emailBody = getServiceOutageEmailBody();
            //     directEmail.setHtmlBody(emailBody);
                
            //     directEmailsToSend.add(directEmail);
            // }
            
            // Mark account as notified (optional)
            
        }
        System.debug('emailsToSend: ' + emailsToSend.size());
        System.debug('directEmailsToSend: ' + directEmailsToSend.size());
        
        // Send templated emails
        if (!emailsToSend.isEmpty()) {
            try {
                Messaging.sendEmail(emailsToSend);
                emailsSent += emailsToSend.size();
                System.debug('Sent ' + emailsToSend.size() + ' templated emails');
            } catch(Exception e) {
                System.debug('Error sending templated emails: ' + e.getMessage());
            }
        }
        
        // Send direct emails
        if (!directEmailsToSend.isEmpty()) {
            try {
                Messaging.sendEmail(directEmailsToSend);
                emailsSent += directEmailsToSend.size();
                System.debug('Sent ' + directEmailsToSend.size() + ' direct emails');
            } catch(Exception e) {
                System.debug('Error sending direct emails: ' + e.getMessage());
            }
        }
        
        // Update Account records if needed
        if (!accountsToUpdate.isEmpty()) {
            try {
                update accountsToUpdate;
                System.debug('Updated ' + accountsToUpdate.size() + ' accounts');
            } catch (DmlException e) {
                System.debug('Error updating Accounts: ' + e.getMessage());
            }
        }
    }
    
    public void finish(Database.BatchableContext context) {
        // Send completion email to admin
        String adminEmail = UserInfo.getUserEmail();
        Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
        String[] toAddresses = new String[] {adminEmail};
        mail.setToAddresses(toAddresses);
        mail.setSubject('Service Outage Notification Batch Completed');
        mail.setPlainTextBody('The Service Outage Notification batch process has completed. Total emails sent: ' + emailsSent);
        Messaging.sendEmail(new Messaging.SingleEmailMessage[] { mail });
        
        System.debug('Service Outage Notification batch process completed. Total emails sent: ' + emailsSent);
    }
    
    // Helper method to generate email body for direct emails (when no contact exists)
    private String getServiceOutageEmailBody() {
        // Basic HTML email that mimics the template
        String body = '<!DOCTYPE html>' +
                      '<html>' +
                      '<head>' +
                      '<style>' +
                      'body { font-family: Arial, sans-serif; }' +
                      '</style>' +
                      '</head>' +
                      '<body>' +
                      '<div style="max-width: 600px; margin: 0 auto; padding: 20px; background-color: #ffffff;">' +
                      '<img src="https://www.renegadeinsurance.com/wp-content/uploads/2022/11/Renegade-Logo.png" alt="Renegade Insurance" style="max-width: 200px; margin-bottom: 20px;" />' +
                      '<p>Dear Customer,</p>' +
                      '<p>We are currently experiencing inbound call issues with our main phone number (770-723-3933) due to a service outage from our phone provider. While they work to resolve this, you can reach us at our temporary number:</p>' +
                      '<p style="font-weight: bold;">📞 470-239-0814</p>' +
                      '<p>We apologize for any inconvenience and appreciate your patience.<br/>' +
                      'If you prefer, you can also connect with us via our <a href="https://insured.renegadeinsurance.com" style="color: #0066cc;">customer portal</a></p>' +
                      '<p>Thank you for your understanding!</p>' +
                      '<p>Best regards,<br/>' +
                      'Arpit Jain,<br/>' +
                      'Senior Manager - Service Operations,<br/>' +
                      'Renegade Insurance<br/>' +
                      '<a href="http://www.renegadeinsurance.com" style="color: #0066cc;">www.renegadeinsurance.com</a></p>' +
                      '</div>' +
                      '</body>' +
                      '</html>';
        return body;
    }
}