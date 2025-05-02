public class RI_SendInsuredEmail implements Database.Batchable<sObject> {
    private String query;
    
    // Constructor to initialize query
    public RI_SendInsuredEmail() {
        this.query = 'SELECT Id, Insured_Email__c, Insured_App_Link__c FROM Account WHERE Insured_Email__c = TRUE';
    }
    
    public Database.QueryLocator start(Database.BatchableContext context) {
        return Database.getQueryLocator(query);
    }
    
    public void execute(Database.BatchableContext context, List<Account> scope) {
        List<Messaging.SingleEmailMessage> emailsToSend = new List<Messaging.SingleEmailMessage>();
        List<Account> accountsToUpdate = new List<Account>();
        
        // Collect Account Ids
        List<Id> accountIds = new List<Id>();
        for (Account acc : scope) {
            accountIds.add(acc.Id);
        }
        
        // Set the Customer App Link before processing emails
        RI_Account_SetInsuredUrl.setInsuredUrl(accountIds);
        
        // Query all required data upfront
        // Get updated Account records
        List<Account> updatedAccounts = [SELECT Id, Insured_Email__c, Insured_App_Link__c 
                                       FROM Account 
                                       WHERE Id IN :accountIds];
        
        // Get all related Contacts in one query
        Map<Id, Contact> accountToContactMap = new Map<Id, Contact>();
        for(Contact c : [SELECT Id, Email, AccountId 
                        FROM Contact 
                        WHERE AccountId IN :accountIds 
                        AND Email != null]) {
            if(!accountToContactMap.containsKey(c.AccountId)) {
                accountToContactMap.put(c.AccountId, c);
            }
        }
        
        // Query EmailTemplate once
        EmailTemplate emailTemplate = [SELECT Id 
                                     FROM EmailTemplate 
                                     WHERE DeveloperName = 'Insured_Send_App_Login_Details' 
                                     AND IsActive = true 
                                     LIMIT 1];
        
        // Query OrgWideEmailAddress once
        OrgWideEmailAddress sender = [SELECT Id, Address 
                                    FROM OrgWideEmailAddress 
                                    WHERE Address = 'donotreply@renegadeinsurance.com' 
                                    AND IsVerified = true 
                                    LIMIT 1];
        
        // Process accounts
        for (Account acc : updatedAccounts) {
            // Proceed only if Insured_App_Link__c is not null and we have a contact
            if (acc.Insured_App_Link__c != null && 
                acc.Insured_Email__c && 
                accountToContactMap.containsKey(acc.Id)) {
                
                Contact receiver = accountToContactMap.get(acc.Id);
                
                // Prepare email message
                Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
                email.setTemplateId(emailTemplate.Id);
                email.setTargetObjectId(receiver.Id);
                email.setReplyTo(sender.Address);
                email.setSaveAsActivity(true);
                email.setWhatId(acc.Id);
                email.setOrgWideEmailAddressId(sender.Id);
                
                emailsToSend.add(email);
                
                // Update Account: Mark the app link sent
                acc.Is_Insured_App_Link_Sent__c = true;
                accountsToUpdate.add(acc);
            }
        }
        
        // Send emails
        if (!emailsToSend.isEmpty()) {
            try {
                Messaging.sendEmail(emailsToSend);
            } catch(Exception e) {
                System.debug('Error sending emails: ' + e.getMessage());
            }
        }
        
        // Update Account records
        if (!accountsToUpdate.isEmpty()) {
            try {
                update accountsToUpdate;
                System.debug('Accounts updated with Insured URLs.');
            } catch (DmlException e) {
                System.debug('Error updating Accounts: ' + e.getMessage());
            }
        }
    }
    
    public void finish(Database.BatchableContext context) {
        System.debug('Batch process finished.');
    }
}