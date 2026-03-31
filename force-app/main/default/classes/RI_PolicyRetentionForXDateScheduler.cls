@SuppressWarnings('PMD.VariableNamingConventions, PMD.ExcessiveParameterList')
public class RI_PolicyRetentionForXDateScheduler extends TF_BaseBatch implements Schedulable {
    Set<Id> notificationToAccountManagerIds = new Set<Id>();
    private EmailTemplate cachedTemplate;
    private CustomNotificationType cachedNotifType;

    public Database.QueryLocator start(Database.BatchableContext BC) {
        cachedTemplate = [
            SELECT Id
            FROM EmailTemplate
            WHERE DeveloperName = 'Policy_Holder_Retention_on_X_Date'
            LIMIT 1
        ];
        cachedNotifType = [
            SELECT Id, DeveloperName
            FROM CustomNotificationType
            WHERE DeveloperName = 'RetentionEmailFailed'
            LIMIT 1
        ];

        // Query all policies where VRNA__X_Date__c is today's date
        return Database.getQueryLocator(
            [
                SELECT
                    Id,
                    Name,
                    VRNA__Next_X_Date__c,
                    VRNA__Account__c,
                    VRNA__Account__r.VRNA__Email__c,
                    VRNA__Account_Manager__r.Email,
                    VRNA__Account_Manager__r.Name,
                    VRNA__Account_Manager__c
                FROM VRNA__Policy__c
                WHERE VRNA__Next_X_Date__c = TODAY AND VRNA__Account_Manager__r.Email != NULL
            ]
        );
    }

    public void execute(Database.BatchableContext BC, List<VRNA__Policy__c> policyList) {
        List<Messaging.SingleEmailMessage> emails = new List<Messaging.SingleEmailMessage>();
        Map<Id, Id> accountVsContactMap = new Map<Id, Id>();
        Map<String, Id> emailVsOWEAMap = new Map<String, Id>();
        Map<Id, VRNA__Policy__c> policyMap = new Map<Id, VRNA__Policy__c>();
        List<Id> accountIds = new List<Id>();
        Set<String> accountManagerEmailAddresses = new Set<String>();

        for (VRNA__Policy__c policy : policyList) {
            accountIds.add(policy.VRNA__Account__c);
            accountManagerEmailAddresses.add(policy.VRNA__Account_Manager__r.Email);
        }

        List<Contact> contacts = RI_ContactSelector.getContactsByAccountIds(accountIds);

        for (Contact contact : contacts) {
            accountVsContactMap.put(contact.AccountId, contact.Id);
        }

        List<OrgWideEmailAddress> oweas = [
            SELECT Id, Address
            FROM OrgWideEmailAddress
            WHERE Address IN :accountManagerEmailAddresses
            LIMIT 1
        ];

        for (OrgWideEmailAddress owea : oweas) {
            emailVsOWEAMap.put(owea.Address, owea.Id);
        }

        for (VRNA__Policy__c policy : policyList) {
            if (
                !accountVsContactMap.containsKey(policy.VRNA__Account__c) ||
                !emailVsOWEAMap.containsKey(policy.VRNA__Account_Manager__r.Email)
            ) {
                sendCustomNotification(policy.Id, policy.VRNA__Account_Manager__c, cachedNotifType.Id, policy.Name);
                continue;
            }

            // Create email message
            Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();

            // Set the template, target object
            email.setTemplateId(cachedTemplate.Id);
            email.setTargetObjectId(accountVsContactMap.get(policy.VRNA__Account__c));
            email.setWhatId(policy.Id);
            email.setOrgWideEmailAddressId(emailVsOWEAMap.get(policy.VRNA__Account_Manager__r.Email));

            emails.add(email);
            policyMap.put(policy.Id, policy);
        }

        // Send emails
        if (!emails.isEmpty()) {
            List<Messaging.SendEmailResult> results = Messaging.sendEmail(emails);

            for (Integer i = 0; i < results.size(); i++) {
                if (!results[i].isSuccess()) {
                    sendCustomNotification(
                        emails[i].getWhatId(),
                        policyMap.get(emails[i].getWhatId()).VRNA__Account_Manager__c,
                        cachedNotifType.Id,
                        policyMap.get(emails[i].getWhatId()).Name
                    );
                    Logger.error(results[i].getErrors().toString());
                }
            }
            Logger.info('RI_PolicyRetentionForXDateScheduler');
            Logger.info(JSON.serialize(emails));
            Logger.saveLog();
        }
    }

    private void sendCustomNotification(id targetId, String recipientsId, Id notificationTypeId, String policyName) {
        Messaging.CustomNotification notification = new Messaging.CustomNotification();

        notification.setTitle('Policy Holder Retention Failure - Immediate Action Required');
        notification.setBody(
            'The system failed to deliver a policy holder retention email for the policy: ' +
                policyName +
                '. Please follow up manually with the policyholder as soon as possible.'
        );
        notification.setNotificationTypeId(notificationTypeId);
        notification.setTargetId(targetId);

        try {
            notification.send(new Set<String>{ recipientsId });
        } catch (Exception e) {
            Logger.error('Problem sending notification: ' + e.getMessage());
        }
    }

    public void execute(SchedulableContext schedulableContext) {
        Database.executeBatch(this);
    }

    // finish() inherited from TF_BaseBatch — logs completion automatically
}
