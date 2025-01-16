global class RI_SendInsuredEmail implements Database.Batchable<sObject> {

    global String query;

    // Constructor to initialize query
    global RI_SendInsuredEmail() {
        this.query = 'SELECT Id, Insured_Email__c, Insured_App_Link__c FROM Account WHERE Insured_Email__c = TRUE';
    }

    global Database.QueryLocator start(Database.BatchableContext BC) {
        return Database.getQueryLocator(query);
    }

    global void execute(Database.BatchableContext BC, List<Account> scope) {
        List<Messaging.SingleEmailMessage> emailsToSend = new List<Messaging.SingleEmailMessage>();
        List<Account> accountsToUpdate = new List<Account>();

        // Collect Account Ids to set the Insured URL first
        List<Id> accountIds = new List<Id>();
        for (Account acc : scope) {
            accountIds.add(acc.Id);
        }

        // Set the Insured App Link before processing emails
        RI_Account_SetInsuredUrl.setInsuredUrl(accountIds);

        // Re-query Account records to get the updated values for Insured_App_Link__c
        List<Account> updatedAccounts = [SELECT Id, Insured_Email__c, Insured_App_Link__c FROM Account WHERE Id IN :accountIds];

        for (Account acc : updatedAccounts) {
            // Proceed only if Insured_App_Link__c is not null
            if (acc.Insured_App_Link__c != null && acc.Insured_Email__c) {
                // Fetch email template
                EmailTemplate emailTemplate = [SELECT Id FROM EmailTemplate WHERE DeveloperName = 'Insured_Send_App_Login_Details' AND IsActive = true LIMIT 1];
                
                // Fetch the contact to send the email to
                Contact receiver = [SELECT Id, Email FROM Contact WHERE AccountId = :acc.Id AND Email != null LIMIT 1];
                
                // Fetch OrgWide Email Address
                OrgWideEmailAddress sender = [SELECT Address FROM OrgWideEmailAddress WHERE Address = 'donotreply@renegadeinsurance.com' AND IsVerified = true LIMIT 1];
                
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
            Messaging.sendEmail(emailsToSend);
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

    global void finish(Database.BatchableContext BC) {
        // Optional: Post-processing after the batch is complete
        System.debug('Batch process finished.');
    }
}