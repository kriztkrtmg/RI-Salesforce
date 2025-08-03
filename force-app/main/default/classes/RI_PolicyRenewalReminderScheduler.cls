/**
 * @description Scheduler and Batch class for sending policy renewal reminder emails.
 * This class handles sending email notifications to account managers and contacts
 * for policies that are approaching their renewal date. Different notification periods
 * are used for Personal (60 days) and Commercial (90 days) policies.
 */
@SuppressWarnings('PMD.VariableNamingConventions, PMD.ExcessiveParameterList')
public class RI_PolicyRenewalReminderScheduler implements Database.Batchable<SObject>, Schedulable {
    // Store account manager IDs for notification tracking
    Set<Id> notificationToAccountManagerIds = new Set<Id>();

    /**
     * @description Start method for the batch process. Queries policies that are approaching renewal.
     * Personal policies: 60 days before expiration
     * Commercial policies: 90 days before expiration
     *
     * @param context The batch context
     * @return Database.QueryLocator for the policies to process
     */
    public Database.QueryLocator start(Database.BatchableContext context) {
        return Database.getQueryLocator(
            [
                SELECT
                    Id,
                    Name,
                    VRNA__Expiration_Date__c,
                    VRNA__Status__c,
                    VRNA__Account__c,
                    VRNA__Account_Manager__r.Email,
                    VRNA__Account_Manager__r.X18_Digit_ID__c,
                    VRNA__Department__c
                FROM VRNA__Policy__c
                WHERE
                    ((VRNA__Expiration_Date__c = :Date.today().addDays(60)
                    AND (VRNA__Department__c = 'Personal'
                    OR VRNA__Department__c = 'Trucking'))
                    OR (VRNA__Expiration_Date__c = :Date.today().addDays(90)
                    AND VRNA__Department__c = 'Commercial'))
                    AND VRNA__Status__c NOT IN ('Cancelled', 'Not Written (Not Sold)', 'Flat Cancelled', 'Non-Renewed')
                    AND RecordType.DeveloperName IN ('Written_P_and_C', 'Written_PL')
                    AND VRNA__Account_Manager__c != NULL
                    AND CCV_Policy__c = FALSE
                    AND VRNA__Account__r.Automated_Insured_Communication__c = TRUE
            ]
        );
    }

    /**
     * @description Execute method for the batch process. Processes each batch of policies
     * and sends renewal reminder emails to relevant contacts and account managers.
     *
     * @param context The batch context
     * @param policyList List of policies to process in this batch
     */
    public void execute(Database.BatchableContext context, List<VRNA__Policy__c> policyList) {
        // Initialize collections for storing data
        List<Messaging.SingleEmailMessage> emails = new List<Messaging.SingleEmailMessage>();
        Map<Id, Id> accountVsContactMap = new Map<Id, Id>();
        Map<String, Id> emailVsOWEAMap = new Map<String, Id>();
        Map<String, Id> templatesMap = new Map<String, Id>();
        Map<String, Account> employeeAccountMap = new Map<String, Account>();
        Set<Id> accountIds = new Set<Id>();
        Set<Id> accountManagerIds = new Set<Id>();
        Set<Id> employeeAccountIds = new Set<Id>();

        // Collect account and account manager IDs from policies
        for (VRNA__Policy__c policy : policyList) {
            accountIds.add(policy.VRNA__Account__c);
            accountManagerIds.add(policy.VRNA__Account_Manager__c);
        }

        // Get email templates for renewal reminders
        List<EmailTemplate> templates = [
            SELECT Id, DeveloperName
            FROM EmailTemplate
            WHERE DeveloperName IN ('Upcoming_PL_Renewal_Reminder_Template', 'Upcoming_CL_Renewal_Reminder_Template')
        ];

        // Map template developer names to their IDs
        for (EmailTemplate template : templates) {
            templatesMap.put(template.DeveloperName, template.Id);
        }

        // Get contacts associated with the accounts
        List<Contact> contacts = RI_ContactSelector.getContactsByAccountIds(new List<Id>(accountIds));
        for (Contact contact : contacts) {
            accountVsContactMap.put(contact.AccountId, contact.Id);
        }

        // Get employee users and their 18-digit IDs
        List<User> employeeUsers = [
            SELECT Id, X18_Digit_ID__c
            FROM User
            WHERE Id IN :accountManagerIds
        ];

        for (User user : employeeUsers) {
            employeeAccountIds.add(user.X18_Digit_ID__c);
        }

        // Get employee accounts and check if they are self-service producers
        List<Account> employeeAccounts = [
            SELECT Id, VRNA__Producers_User_Record__c, Is_Self_Service_Producer__c, Automated_Insured_Communication__c
            FROM Account
            WHERE
                VRNA__Producers_User_Record__c IN :employeeAccountIds
                AND VRNA__Active_Employee__c = TRUE
                AND RecordType.DeveloperName = 'Employee'
        ];

        for (Account account : employeeAccounts) {
            employeeAccountMap.put(account.VRNA__Producers_User_Record__c, account);
        }

        // Get organization-wide email address for sending emails
        List<OrgWideEmailAddress> oweas = [
            SELECT Id, Address
            FROM OrgWideEmailAddress
            WHERE Address = 'donotreply@renegadeinsurance.com' AND IsVerified = TRUE
            LIMIT 1
        ];

        // Process each policy and create email messages
        for (VRNA__Policy__c policy : policyList) {
            // Determine the appropriate template based on department
            String templateDeveloperName = (policy.VRNA__Department__c.equals('Commercial') ||
                policy.VRNA__Department__c.equals('Trucking'))
                ? 'Upcoming_CL_Renewal_Reminder_Template'
                : 'Upcoming_PL_Renewal_Reminder_Template';

            // Check if all required data is available for sending the email
            if (
                accountVsContactMap.containsKey(policy.VRNA__Account__c) &&
                templatesMap.containsKey(templateDeveloperName) &&
                !oweas.isEmpty() &&
                employeeAccountMap.containsKey(policy.VRNA__Account_Manager__r.X18_Digit_ID__c) &&
                !employeeAccountMap.get(policy.VRNA__Account_Manager__r.X18_Digit_ID__c).Is_Self_Service_Producer__c &&
                employeeAccountMap.get(policy.VRNA__Account_Manager__r.X18_Digit_ID__c)
                    .Automated_Insured_Communication__c == true
            ) {
                Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();

                // Configure email settings
                email.setTemplateId(templatesMap.get(templateDeveloperName));
                email.setTargetObjectId(accountVsContactMap.get(policy.VRNA__Account__c));
                email.setWhatId(policy.Id);
                email.setOrgWideEmailAddressId(oweas[0].Id);
                email.setReplyTo(policy.VRNA__Account_Manager__r.Email);
                email.setCcAddresses(new List<String>{ policy.VRNA__Account_Manager__r.Email });

                emails.add(email);
            }
        }

        // Send emails if any were created
        if (!emails.isEmpty()) {
            sendAndLogEmails(emails);
        }
    }

    /**
     * @description Sends the prepared emails and logs any failures
     * @param emails List of email messages to send
     */
    private void sendAndLogEmails(List<Messaging.SingleEmailMessage> emails) {
        List<Messaging.SendEmailResult> results = Messaging.sendEmail(emails, false);
        for (Messaging.SendEmailResult result : results) {
            if (result.isSuccess()) {
                continue;
            }
            Logger.error('Failed to send email notification: ' + result.getErrors()[0].getMessage());
        }
        Logger.saveLog();
    }

    /**
     * @description Schedulable interface implementation
     * @param schedulableContext The schedulable context
     */
    public void execute(SchedulableContext schedulableContext) {
        Database.executeBatch(this);
    }

    /**
     * @description Finish method for the batch process
     * @param context The batch context
     */
    public void finish(Database.BatchableContext context) {
        Logger.info('RI_PolicyRenewalReminderScheduler Batch Completed');
        Logger.saveLog();
    }
}
