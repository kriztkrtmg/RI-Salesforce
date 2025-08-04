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
                    VRNA__Account_Manager__c,
                    VRNA__Account_Manager__r.Email,
                    VRNA__House__c,
                    VRNA__Primary_Producer__c,
                    VRNA__Primary_Producer__r.Email,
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
                    AND Related_Branch__r.Insured_Communication__c = TRUE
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
        if (policyList.isEmpty()) {
            return;
        }

        // Collect required data for email processing
        EmailProcessingData processingData = collectProcessingData(policyList);

        // Create and send emails
        List<Messaging.SingleEmailMessage> emails = createEmailMessages(policyList, processingData);

        if (!emails.isEmpty()) {
            sendAndLogEmails(emails);
        }
    }

    /**
     * @description Collects all required data for email processing
     * @param policyList List of policies to process
     * @return EmailProcessingData containing all required mappings and data
     */
    private EmailProcessingData collectProcessingData(List<VRNA__Policy__c> policyList) {
        EmailProcessingData data = new EmailProcessingData();

        // Collect account and producer IDs
        Set<Id> accountIds = new Set<Id>();
        Set<Id> producerIds = new Set<Id>();

        for (VRNA__Policy__c policy : policyList) {
            accountIds.add(policy.VRNA__Account__c);
            if (policy.VRNA__House__c == false) {
                producerIds.add(policy.VRNA__Primary_Producer__c);
            }
        }

        // Get email templates
        data.templatesMap = getEmailTemplates();

        // Get contacts for accounts
        data.accountVsContactMap = getAccountContactMap(accountIds);

        // Get employee accounts
        data.employeeAccountMap = getEmployeeAccountMap(producerIds);

        // Get organization-wide email address
        data.orgWideEmailAddress = getOrgWideEmailAddress();

        return data;
    }

    /**
     * @description Retrieves email templates for renewal reminders
     * @return Map of template developer names to their IDs
     */
    private Map<String, Id> getEmailTemplates() {
        Map<String, Id> templatesMap = new Map<String, Id>();

        List<EmailTemplate> templates = [
            SELECT Id, DeveloperName
            FROM EmailTemplate
            WHERE DeveloperName IN ('Upcoming_PL_Renewal_Reminder_Template', 'Upcoming_CL_Renewal_Reminder_Template')
        ];

        for (EmailTemplate template : templates) {
            templatesMap.put(template.DeveloperName, template.Id);
        }

        return templatesMap;
    }

    /**
     * @description Retrieves contacts for the given account IDs
     * @param accountIds Set of account IDs
     * @return Map of account ID to contact ID
     */
    private Map<Id, Id> getAccountContactMap(Set<Id> accountIds) {
        Map<Id, Id> accountVsContactMap = new Map<Id, Id>();

        List<Contact> contacts = RI_ContactSelector.getContactsByAccountIds(new List<Id>(accountIds));
        for (Contact contact : contacts) {
            accountVsContactMap.put(contact.AccountId, contact.Id);
        }

        return accountVsContactMap;
    }

    /**
     * @description Retrieves employee accounts for the given producer IDs
     * @param producerIds Set of producer IDs
     * @return Map of producer ID to employee account
     */
    private Map<String, Account> getEmployeeAccountMap(Set<Id> producerIds) {
        Map<String, Account> employeeAccountMap = new Map<String, Account>();

        if (producerIds.isEmpty()) {
            return employeeAccountMap;
        }

        List<Account> employeeAccounts = [
            SELECT Id, VRNA__Producers_User_Record__c, Is_Self_Service_Producer__c, Automated_Insured_Communication__c
            FROM Account
            WHERE
                VRNA__Producers_User_Record__c IN :producerIds
                AND VRNA__Active_Employee__c = TRUE
                AND RecordType.DeveloperName = 'Employee'
        ];

        for (Account account : employeeAccounts) {
            employeeAccountMap.put(account.VRNA__Producers_User_Record__c, account);
        }

        return employeeAccountMap;
    }

    /**
     * @description Retrieves the organization-wide email address
     * @return OrgWideEmailAddress record or null if not found
     */
    private OrgWideEmailAddress getOrgWideEmailAddress() {
        List<OrgWideEmailAddress> oweas = [
            SELECT Id, Address
            FROM OrgWideEmailAddress
            WHERE Address = 'donotreply@renegadeinsurance.com' AND IsVerified = TRUE
            LIMIT 1
        ];

        return oweas.isEmpty() ? null : oweas[0];
    }

    /**
     * @description Creates email messages for the policies
     * @param policyList List of policies to process
     * @param processingData Data required for email processing
     * @return List of email messages to send
     */
    private List<Messaging.SingleEmailMessage> createEmailMessages(
        List<VRNA__Policy__c> policyList,
        EmailProcessingData processingData
    ) {
        List<Messaging.SingleEmailMessage> emails = new List<Messaging.SingleEmailMessage>();

        for (VRNA__Policy__c policy : policyList) {
            Messaging.SingleEmailMessage email = createEmailForPolicy(policy, processingData);
            if (email != null) {
                emails.add(email);
            }
        }

        return emails;
    }

    /**
     * @description Creates an email message for a single policy
     * @param policy The policy to create email for
     * @param processingData Data required for email processing
     * @return Email message or null if email should not be sent
     */
    private Messaging.SingleEmailMessage createEmailForPolicy(
        VRNA__Policy__c policy,
        EmailProcessingData processingData
    ) {
        // Determine template based on department
        String templateDeveloperName = getTemplateForDepartment(policy.VRNA__Department__c);

        // Check if email should be sent
        if (!shouldSendEmailForPolicy(policy, processingData, templateDeveloperName)) {
            return null;
        }

        // Create email message
        Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();

        String senderEmail = getSenderEmail(policy);

        email.setTemplateId(processingData.templatesMap.get(templateDeveloperName));
        email.setTargetObjectId(processingData.accountVsContactMap.get(policy.VRNA__Account__c));
        email.setWhatId(policy.Id);
        email.setOrgWideEmailAddressId(processingData.orgWideEmailAddress.Id);
        email.setReplyTo(senderEmail);
        email.setCcAddresses(new List<String>{ senderEmail });

        return email;
    }

    /**
     * @description Determines the appropriate template based on department
     * @param department The policy department
     * @return Template developer name
     */
    private String getTemplateForDepartment(String department) {
        return (department == 'Commercial' ||
            department == 'Trucking')
            ? 'Upcoming_CL_Renewal_Reminder_Template'
            : 'Upcoming_PL_Renewal_Reminder_Template';
    }

    /**
     * @description Determines if an email should be sent for the policy
     * @param policy The policy to check
     * @param processingData Data required for email processing
     * @param templateDeveloperName The template developer name
     * @return True if email should be sent, false otherwise
     */
    private Boolean shouldSendEmailForPolicy(
        VRNA__Policy__c policy,
        EmailProcessingData processingData,
        String templateDeveloperName
    ) {
        // Check if all required data is available
        if (
            !processingData.accountVsContactMap.containsKey(policy.VRNA__Account__c) ||
            !processingData.templatesMap.containsKey(templateDeveloperName) ||
            processingData.orgWideEmailAddress == null
        ) {
            return false;
        }

        // Check if producer is eligible for automated communication
        return isProducerEligibleForCommunication(policy, processingData.employeeAccountMap);
    }

    /**
     * @description Checks if the producer is eligible for automated communication
     * @param policy The policy to check
     * @param employeeAccountMap Map of producer IDs to employee accounts
     * @return True if producer is eligible, false otherwise
     */
    private Boolean isProducerEligibleForCommunication(
        VRNA__Policy__c policy,
        Map<String, Account> employeeAccountMap
    ) {
        if (policy.VRNA__House__c == true) {
            return true; // House policies are always eligible
        }

        if (!employeeAccountMap.containsKey(policy.VRNA__Primary_Producer__c)) {
            return false;
        }

        Account employeeAccount = employeeAccountMap.get(policy.VRNA__Primary_Producer__c);
        return !employeeAccount.Is_Self_Service_Producer__c &&
            employeeAccount.Automated_Insured_Communication__c == true;
    }

    /**
     * @description Gets the sender email for the policy
     * @param policy The policy
     * @return Sender email address
     */
    private String getSenderEmail(VRNA__Policy__c policy) {
        return policy.VRNA__House__c == true
            ? policy.VRNA__Account_Manager__r.Email
            : policy.VRNA__Primary_Producer__r.Email;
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

    /**
     * @description Inner class to hold all data required for email processing
     */
    private class EmailProcessingData {
        Map<String, Id> templatesMap;
        Map<Id, Id> accountVsContactMap;
        Map<String, Account> employeeAccountMap;
        OrgWideEmailAddress orgWideEmailAddress;

        EmailProcessingData() {
            templatesMap = new Map<String, Id>();
            accountVsContactMap = new Map<Id, Id>();
            employeeAccountMap = new Map<String, Account>();
        }
    }
}
