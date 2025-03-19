public class RI_SendNonRenewalEmailForTravelers implements Database.Batchable<sObject> {  
    private Set<Id> policyIds;

    public RI_SendNonRenewalEmailForTravelers(List<Id> policyIds) {
        this.policyIds = new Set<Id>(policyIds);
    }

    public Database.QueryLocator start(Database.BatchableContext batchableContext) {
        return Database.getQueryLocator([
            SELECT Id, VRNA__Account__c 
            FROM VRNA__Policy__c 
            WHERE Id IN :policyIds
        ]);
    }

    public void execute(Database.BatchableContext batchableContext, List<VRNA__Policy__c> scope) {
        try {
            // Extract Account IDs
            Set<Id> accountIds = new Set<Id>();
            for (VRNA__Policy__c policy : scope) {
                if (policy.VRNA__Account__c != null) {
                    accountIds.add(policy.VRNA__Account__c);
                }
            }

            // Fetch latest created contact per account
            Map<Id, Contact> accountToLatestContactMap = getLatestContacts(accountIds);

            // Fetch Email Template & OrgWideEmailAddress
            EmailTemplate emailTemplate;
            OrgWideEmailAddress sender;

            try {
                emailTemplate = [
                    SELECT Id 
                    FROM EmailTemplate 
                    WHERE DeveloperName = 'Non_Renewal_Email_Travelers' 
                    AND IsActive = true 
                    LIMIT 1
                ];
            } catch (Exception e) {
                Logger.Error('Error fetching EmailTemplate: ' + e.getMessage());
                return;
            }

            try {
                sender = [
                    SELECT Id, Address 
                    FROM OrgWideEmailAddress 
                    WHERE Address = 'donotreply@renegadeinsurance.com' 
                    AND IsVerified = true 
                    LIMIT 1
                ];
            } catch (Exception e) {
                Logger.Error('Error fetching OrgWideEmailAddress: ' + e.getMessage());
                return;
            }

            // Prepare and send emails
            List<Messaging.SingleEmailMessage> emailsToSend = new List<Messaging.SingleEmailMessage>();
            for (VRNA__Policy__c policy : scope) {
                Contact receiver = accountToLatestContactMap.get(policy.VRNA__Account__c);
                if (receiver == null) {
                    Logger.Warn('No valid contact found for AccountId: ' + policy.VRNA__Account__c);
                    continue;
                }

                Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
                email.setTemplateId(emailTemplate.Id);
                email.setTargetObjectId(receiver.Id);
                email.setReplyTo(sender.Address);
                email.setSaveAsActivity(true);
                email.setWhatId(policy.Id);
                email.setOrgWideEmailAddressId(sender.Id);

                emailsToSend.add(email);
            }

            // Send emails in bulk
            if (!emailsToSend.isEmpty()) {
                try {
                    Messaging.sendEmail(emailsToSend, false);
                } catch (Exception e) {
                    Logger.Error('Error sending emails: ' + e.getMessage());
                }
            }

        } catch (Exception e) {
            Logger.Error('Unexpected error in execute method: ' + e.getMessage());
        }
    }

    public void finish(Database.BatchableContext batchableContext) {
        Logger.info('RI_SendNonRenewalEmailForTravelers Batch Completed');
        Logger.saveLog();
    }

    /**
     * Fetches the latest created Contact per Account where Email is not null.
     */
    private Map<Id, Contact> getLatestContacts(Set<Id> accountIds) {
        Map<Id, Contact> accountToLatestContactMap = new Map<Id, Contact>();

        try {
            List<Contact> contacts = [
                SELECT Id, Email, AccountId, CreatedDate 
                FROM Contact 
                WHERE AccountId IN :accountIds 
                AND Email != null 
                ORDER BY CreatedDate DESC
            ];

            for (Contact c : contacts) {
                if (!accountToLatestContactMap.containsKey(c.AccountId)) {
                    accountToLatestContactMap.put(c.AccountId, c);
                }
            }
        } catch (Exception e) {
            Logger.Error('Error fetching latest contacts: ' + e.getMessage());
        }

        return accountToLatestContactMap;
    }
}