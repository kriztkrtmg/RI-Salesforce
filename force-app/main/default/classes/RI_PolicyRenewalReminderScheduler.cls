/**
 * @description Scheduler and Batch class for sending policy renewal reminder emails.
 * This class handles sending email notifications to account managers and contacts
 * for policies that are approaching their renewal date. Different notification periods
 * are used for Personal (60 days) and Commercial (90 days) policies.
 * Platform branch policies are excluded from automated reminders.
 */
public class RI_PolicyRenewalReminderScheduler implements Database.Batchable<SObject>, Schedulable {
    Set<Id> notificationToAccountManagerIds = new Set<Id>();

    /**
     * @description Start method for the batch process. Queries policies that are approaching renewal.
     * Personal policies: 60 days before expiration
     * Commercial policies: 90 days before expiration
     * Platform branch policies are excluded.
     *
     * @param context The batch context
     * @return Database.QueryLocator for the policies to process
     */
    public Database.QueryLocator start(Database.BatchableContext context) {
        PolicyQueryCriteria criteria = new PolicyQueryCriteria();
        return Database.getQueryLocator(buildPolicyQuery(criteria));
    }

    /**
     * @description Builds the SOQL query string for policies
     * @param criteria The query criteria object
     * @return SOQL query string
     */
    private String buildPolicyQuery(PolicyQueryCriteria criteria) {
        return String.format(
            'SELECT Id, Name, VRNA__Expiration_Date__c, VRNA__Status__c, VRNA__Account__c, ' +
                'VRNA__Account_Manager__c, VRNA__Account_Manager__r.Email, VRNA__House__c, ' +
                'VRNA__Primary_Producer__c, VRNA__Primary_Producer__r.Email, VRNA__Department__c ' +
                'FROM VRNA__Policy__c ' +
                'WHERE {0} AND {1} AND {2} AND {3} AND {4} AND {5} AND {6} AND {7} AND {8}',
            new List<String>{
                buildExpirationDateCondition(criteria),
                buildStatusCondition(criteria),
                buildRecordTypeCondition(criteria),
                'VRNA__Account_Manager__c != NULL',
                'CCV_Policy__c = FALSE',
                'VRNA__Account__r.Automated_Insured_Communication__c = TRUE',
                'Related_Branch__r.Insured_Communication__c = TRUE',
                'Pay_Mode__c NOT IN (\'Autopay\')',
                'VRNA__Agency__c != \'Renegade Insurance LLC\''
            }
        );
    }

    /**
     * @description Builds the expiration date condition for the query
     * @param criteria The query criteria object
     * @return SOQL condition string
     */
    private String buildExpirationDateCondition(PolicyQueryCriteria criteria) {
        String personalCondition = String.format(
            '(VRNA__Expiration_Date__c = {0} AND (VRNA__Department__c = \'Personal\' OR VRNA__Department__c = \'Trucking\'))',
            new List<String>{ String.valueOf(criteria.personalExpirationDate) }
        );
        String commercialCondition = String.format(
            '(VRNA__Expiration_Date__c = {0} AND VRNA__Department__c = \'Commercial\')',
            new List<String>{ String.valueOf(criteria.commercialExpirationDate) }
        );
        return '(' + personalCondition + ' OR ' + commercialCondition + ')';
    }

    /**
     * @description Builds the status condition for the query
     * @param criteria The query criteria object
     * @return SOQL condition string
     */
    private String buildStatusCondition(PolicyQueryCriteria criteria) {
        return 'VRNA__Status__c NOT IN (\'' + String.join(new List<String>(criteria.excludedStatuses), '\',\'') + '\')';
    }

    /**
     * @description Builds the record type condition for the query
     * @param criteria The query criteria object
     * @return SOQL condition string
     */
    private String buildRecordTypeCondition(PolicyQueryCriteria criteria) {
        return 'RecordType.DeveloperName IN (\'' +
            String.join(new List<String>(criteria.validRecordTypes), '\',\'') +
            '\')';
    }

    /**
     * @description Gets the expiration date for personal policies (60 days from today)
     * @return Date 60 days from today
     */
    private Date getPersonalExpirationDate() {
        return Date.today().addDays(60);
    }

    /**
     * @description Gets the expiration date for commercial policies (90 days from today)
     * @return Date 90 days from today
     */
    private Date getCommercialExpirationDate() {
        return Date.today().addDays(90);
    }

    /**
     * @description Gets the set of excluded policy statuses
     * @return Set of excluded status values
     */
    private Set<String> getExcludedStatuses() {
        return new Set<String>{ 'Cancelled', 'Not Written (Not Sold)', 'Flat Cancelled', 'Non-Renewed' };
    }

    /**
     * @description Gets the set of valid record types
     * @return Set of valid record type developer names
     */
    private Set<String> getValidRecordTypes() {
        return new Set<String>{ 'Written_P_and_C', 'Written_PL' };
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

        EmailProcessingData processingData = collectProcessingData(policyList);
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
        Set<Id> accountIds = new Set<Id>();
        Set<Id> producerIds = new Set<Id>();

        for (VRNA__Policy__c policy : policyList) {
            accountIds.add(policy.VRNA__Account__c);
            if (!policy.VRNA__House__c) {
                producerIds.add(policy.VRNA__Primary_Producer__c);
            }
        }

        data.templatesMap = getEmailTemplates();
        data.accountVsContactMap = getAccountContactMap(accountIds);
        data.employeeAccountMap = getEmployeeAccountMap(producerIds);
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
     * @description Retrieves blacklisted email addresses from Custom Metadata Type filtered by blacklist type
     * @param blacklistType The type of blacklist context (e.g., 'CC')
     * @return List of blacklisted email addresses for the specified type
     */
    private List<String> blacklistedEmailAddresses(String blacklistType) {
        if (String.isBlank(blacklistType)) {
            return new List<String>();
        }

        // TODO: Agency Level Blacklist Email Addresses
        // 1. Get the agency name from the policy
        // 2. Get the agency level blacklist email addresses from the custom metadata type
        // 3. Add the agency level blacklist email addresses to the list of blacklisted email addresses
        // 4. Return the list of blacklisted email addresses

        List<String> blacklistedEmails = new List<String>();
        List<Blacklisted_Email__mdt> blacklistedEmailRecords = [
            SELECT Email_Address__c
            FROM Blacklisted_Email__mdt
            WHERE Email_Address__c != NULL AND Blacklist_Type__c = :blacklistType
        ];

        for (Blacklisted_Email__mdt record : blacklistedEmailRecords) {
            if (String.isNotBlank(record.Email_Address__c)) {
                blacklistedEmails.add(record.Email_Address__c.toLowerCase().trim());
            }
        }

        return blacklistedEmails;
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
        List<String> blacklistedEmails = blacklistedEmailAddresses('CC');

        for (VRNA__Policy__c policy : policyList) {
            Messaging.SingleEmailMessage email = createEmailForPolicy(policy, processingData, blacklistedEmails);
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
     * @param blacklistedEmails List of blacklisted email addresses to exclude
     * @return Email message or null if email should not be sent
     */
    private Messaging.SingleEmailMessage createEmailForPolicy(
        VRNA__Policy__c policy,
        EmailProcessingData processingData,
        List<String> blacklistedEmails
    ) {
        EmailValidator validator = new EmailValidator(policy, processingData);

        if (!validator.isValid()) {
            return null;
        }

        return new EmailBuilder(policy, processingData, blacklistedEmails).build();
    }

    /**
     * @description Sends the prepared emails and logs any failures
     * @param emails List of email messages to send
     */
    private void sendAndLogEmails(List<Messaging.SingleEmailMessage> emails) {
        List<Messaging.SendEmailResult> results = Messaging.sendEmail(emails, false);

        for (Messaging.SendEmailResult result : results) {
            if (!result.isSuccess()) {
                Logger.error('Failed to send email notification: ' + result.getErrors()[0].getMessage());
            }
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

    /**
     * @description Inner class to hold policy query criteria
     */
    private class PolicyQueryCriteria {
        Date personalExpirationDate;
        Date commercialExpirationDate;
        Set<String> excludedStatuses;
        Set<String> validRecordTypes;

        PolicyQueryCriteria() {
            this.personalExpirationDate = Date.today().addDays(60);
            this.commercialExpirationDate = Date.today().addDays(90);
            this.excludedStatuses = new Set<String>{
                'Cancelled',
                'Not Written (Not Sold)',
                'Flat Cancelled',
                'Non-Renewed'
            };
            this.validRecordTypes = new Set<String>{ 'Written_P_and_C', 'Written_PL' };
        }
    }

    /**
     * @description Inner class to validate email sending conditions
     */
    private class EmailValidator {
        private VRNA__Policy__c policy;
        private EmailProcessingData processingData;
        private String templateDeveloperName;

        EmailValidator(VRNA__Policy__c policy, EmailProcessingData processingData) {
            this.policy = policy;
            this.processingData = processingData;
            this.templateDeveloperName = determineTemplateName();
        }

        Boolean isValid() {
            return hasRequiredData() && isProducerEligible();
        }

        private String determineTemplateName() {
            Set<String> commercialDepartments = new Set<String>{ 'Commercial', 'Trucking' };
            return commercialDepartments.contains(policy.VRNA__Department__c)
                ? 'Upcoming_CL_Renewal_Reminder_Template'
                : 'Upcoming_PL_Renewal_Reminder_Template';
        }

        private Boolean hasRequiredData() {
            return processingData.accountVsContactMap.containsKey(policy.VRNA__Account__c) &&
                processingData.templatesMap.containsKey(templateDeveloperName) &&
                processingData.orgWideEmailAddress != null;
        }

        private Boolean isProducerEligible() {
            if (policy.VRNA__House__c) {
                return true;
            }

            Account employeeAccount = processingData.employeeAccountMap.get(policy.VRNA__Primary_Producer__c);

            if (employeeAccount == null) {
                return false;
            }

            return !employeeAccount.Is_Self_Service_Producer__c && employeeAccount.Automated_Insured_Communication__c;
        }

        String getTemplateName() {
            return templateDeveloperName;
        }
    }

    /**
     * @description Inner class to build email messages
     */
    private class EmailBuilder {
        private VRNA__Policy__c policy;
        private EmailProcessingData processingData;
        private List<String> blacklistedEmails;

        EmailBuilder(VRNA__Policy__c policy, EmailProcessingData processingData, List<String> blacklistedEmails) {
            this.policy = policy;
            this.processingData = processingData;
            this.blacklistedEmails = blacklistedEmails;
        }

        Messaging.SingleEmailMessage build() {
            Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
            EmailValidator validator = new EmailValidator(policy, processingData);
            String senderEmail = getSenderEmail();

            email.setTemplateId(processingData.templatesMap.get(validator.getTemplateName()));
            email.setTargetObjectId(processingData.accountVsContactMap.get(policy.VRNA__Account__c));
            email.setWhatId(policy.Id);
            email.setOrgWideEmailAddressId(processingData.orgWideEmailAddress.Id);
            email.setReplyTo(senderEmail);

            addCcIfNotBlacklisted(email, senderEmail);

            return email;
        }

        private String getSenderEmail() {
            return policy.VRNA__House__c
                ? policy.VRNA__Account_Manager__r.Email
                : policy.VRNA__Primary_Producer__r.Email;
        }

        private void addCcIfNotBlacklisted(Messaging.SingleEmailMessage email, String senderEmail) {
            if (String.isBlank(senderEmail)) {
                return;
            }

            String normalizedEmail = senderEmail.toLowerCase().trim();

            if (!blacklistedEmails.contains(normalizedEmail)) {
                email.setCcAddresses(new List<String>{ senderEmail });
            }
        }
    }
}
