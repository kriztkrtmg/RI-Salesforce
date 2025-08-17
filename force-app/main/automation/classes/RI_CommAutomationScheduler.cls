/**
 * @description Scheduler for Communication Automation
 *              Handles scheduling and batch processing of a single communication automation
 * @author AI Assistant
 */
public with sharing class RI_CommAutomationScheduler implements Schedulable, Database.Batchable<sObject>, Database.Stateful {
    private Id automationId; // The automation to process
    private Communication_Automation__c automation; // The automation being processed
    private DateTime executionTime;
    private Integer recordsProcessed = 0;
    private Integer recordsFailed = 0;

    /**
     * @description Constructor for processing specific automation
     * @param automationId The ID of the automation to process
     */
    public RI_CommAutomationScheduler(Id automationId) {
        this.automationId = automationId;
        this.executionTime = DateTime.now();
    }

    /**
     * @description Schedulable execute method - called by Salesforce scheduler
     * @param context The schedulable context
     */
    public void execute(SchedulableContext context) {
        try {
            System.debug('=== SCHEDULABLE EXECUTE CALLED ===');
            System.debug('Processing automation: ' + this.automationId);

            // Process the specific automation
            Database.executeBatch(new RI_CommAutomationScheduler(this.automationId), 10);
        } catch (Exception e) {
            System.debug('Error in schedulable execute: ' + e.getMessage());
            System.debug('Exception: ' + e.getStackTraceString());
        }
    }

    /**
     * @description Batch start method - queries target records based on automation configuration
     * @param context The batchable context
     * @return Database.QueryLocator for target records
     */
    public Database.QueryLocator start(Database.BatchableContext context) {
        try {
            System.debug('=== BATCH START ===');

            // Load the automation configuration
            loadAutomation();

            if (this.automation == null) {
                System.debug('No automation found, returning empty query');
                return Database.getQueryLocator('SELECT Id FROM Account WHERE Id = null');
            }

            System.debug('Processing automation: ' + this.automation.Name);
            System.debug('Target Object: ' + this.automation.Target_Object__c);
            System.debug('Where Clause: ' + this.automation.Where_Clause__c);

            // Build the query for target records
            String targetQuery = buildTargetQuery();
            System.debug('Target Query: ' + targetQuery);

            return Database.getQueryLocator(targetQuery);
        } catch (Exception e) {
            System.debug('Error in batch start: ' + e.getMessage());
            System.debug('Exception: ' + e.getStackTraceString());
            return Database.getQueryLocator('SELECT Id FROM Account WHERE Id = null');
        }
    }

    /**
     * @description Batch execute method - processes target records
     * @param context The batchable context
     * @param scope The list of target records to process
     */
    public void execute(Database.BatchableContext context, List<sObject> scope) {
        try {
            System.debug('=== BATCH EXECUTE ===');
            System.debug('Processing ' + scope.size() + ' target records');

            // Check onboarding automation toggle and filter records
            Date executionDate = Date.today();
            List<sObject> recordsToProcess = RI_SkippedAutomationHandler.processAutomationWithOnboardingCheck(
                this.automation,
                scope,
                executionDate
            );

            System.debug(
                'After onboarding check: ' +
                    recordsToProcess.size() +
                    ' records to process out of ' +
                    scope.size() +
                    ' total records'
            );

            if (recordsToProcess.isEmpty()) {
                System.debug('No records to process after onboarding check');
                return;
            }

            // Pre-collect all IDs and data needed for the entire scope
            Map<String, Object> bulkData = collectBulkData(recordsToProcess);

            // Process each target record with pre-collected data
            for (sObject targetRecord : recordsToProcess) {
                try {
                    processTargetRecord(targetRecord, bulkData);
                    this.recordsProcessed++;
                } catch (Exception e) {
                    System.debug('Error processing target record ' + targetRecord.Id + ': ' + e.getMessage());
                    this.recordsFailed++;
                }
            }
        } catch (Exception e) {
            System.debug('Error in batch execute: ' + e.getMessage());
            System.debug('Exception: ' + e.getStackTraceString());
        }
    }

    /**
     * @description Collects all IDs and data needed for the entire scope in bulk
     * @param scope The list of target records
     * @return Map containing all pre-queried data
     */
    private Map<String, Object> collectBulkData(List<sObject> scope) {
        Map<String, Object> bulkData = new Map<String, Object>();

        // Only collect email-related data if email automations are configured
        if (!this.automation.Email_Automations__r.isEmpty()) {
            // Collect all producer and account manager IDs from the entire scope
            Set<Id> producerIds = new Set<Id>();
            Set<Id> accountManagerIds = new Set<Id>();
            Set<Id> accountIds = new Set<Id>();

            for (sObject targetRecord : scope) {
                if (this.automation.Target_Object__c == 'VRNA__Policy__c') {
                    if (targetRecord.get('VRNA__Primary_Producer__c') != null) {
                        producerIds.add((Id) targetRecord.get('VRNA__Primary_Producer__c'));
                    }
                    if (targetRecord.get('VRNA__Account_Manager__c') != null) {
                        accountManagerIds.add((Id) targetRecord.get('VRNA__Account_Manager__c'));
                    }
                    if (targetRecord.get('VRNA__Account__c') != null) {
                        accountIds.add((Id) targetRecord.get('VRNA__Account__c'));
                    }
                } else if (this.automation.Target_Object__c == 'Account') {
                    // For Account, extract producer and account manager from related policies
                    if (targetRecord.getSObjects('VRNA__Policies__r') != null) {
                        for (sObject policy : targetRecord.getSObjects('VRNA__Policies__r')) {
                            if (policy.get('VRNA__Primary_Producer__c') != null) {
                                producerIds.add((Id) policy.get('VRNA__Primary_Producer__c'));
                            }
                            if (policy.get('VRNA__Account_Manager__c') != null) {
                                accountManagerIds.add((Id) policy.get('VRNA__Account_Manager__c'));
                            }
                        }
                    }
                    accountIds.add(targetRecord.Id);
                }
            }

            // Query org-wide email addresses once
            Map<String, Id> orgWideEmailMap = new Map<String, Id>();
            List<OrgWideEmailAddress> orgWideEmails = [
                SELECT Id, Address
                FROM OrgWideEmailAddress
                WHERE Address = 'donotreply@renegadeinsurance.com' AND IsVerified = TRUE
            ];

            if (!orgWideEmails.isEmpty()) {
                orgWideEmailMap.put('donotreply@renegadeinsurance.com', orgWideEmails[0].Id);
            }

            // Query producer users in bulk
            Map<Id, User> producerUserMap = new Map<Id, User>();
            if (!producerIds.isEmpty()) {
                producerUserMap = new Map<Id, User>(
                    [
                        SELECT Id, Email
                        FROM User
                        WHERE Id IN :producerIds AND Email != NULL
                    ]
                );
            }

            // Query account manager users in bulk
            Map<Id, User> accountManagerUserMap = new Map<Id, User>();
            if (!accountManagerIds.isEmpty()) {
                accountManagerUserMap = new Map<Id, User>(
                    [
                        SELECT Id, Email
                        FROM User
                        WHERE Id IN :accountManagerIds AND Email != NULL
                    ]
                );
            }

            // Query contacts for all accounts in bulk
            Map<Id, List<Contact>> accountContactsMap = new Map<Id, List<Contact>>();
            if (!accountIds.isEmpty()) {
                List<Contact> allContacts = [
                    SELECT Id, AccountId, Email
                    FROM Contact
                    WHERE AccountId IN :accountIds AND Email != NULL
                    ORDER BY AccountId, CreatedDate ASC
                ];

                for (Contact contact : allContacts) {
                    if (!accountContactsMap.containsKey(contact.AccountId)) {
                        accountContactsMap.put(contact.AccountId, new List<Contact>());
                    }
                    accountContactsMap.get(contact.AccountId).add(contact);
                }
            }

            // Store all email-related data in the map
            bulkData.put('orgWideEmailMap', orgWideEmailMap);
            bulkData.put('producerUserMap', producerUserMap);
            bulkData.put('accountManagerUserMap', accountManagerUserMap);
            bulkData.put('accountContactsMap', accountContactsMap);
        }

        return bulkData;
    }

    /**
     * @description Batch finish method - updates automation status and logs
     * @param context The batchable context
     */
    public void finish(Database.BatchableContext context) {
        try {
            System.debug('=== BATCH FINISH ===');
            System.debug('Records processed: ' + this.recordsProcessed);
            System.debug('Records failed: ' + this.recordsFailed);

            if (this.automation != null) {
                // Update the automation's last execution time
                this.automation.Last_Execution_Time__c = DateTime.now();

                // Get the next execution time from the scheduled job
                this.automation.Next_Execution_Time__c = getNextExecutionTimeFromJob();

                // For "Once" frequency, deactivate the automation after execution
                if (this.automation.Schedule_Frequency__c == 'Once') {
                    this.automation.Is_Active__c = false;
                    this.automation.Next_Execution_Time__c = null; // No next execution for "Once" automations
                    System.debug('Deactivating "Once" automation after execution: ' + this.automation.Name);

                    // Remove the scheduled job from the scheduler
                    try {
                        removeAutomationSchedule(this.automation.Id);
                        System.debug('Successfully removed "Once" automation from scheduler: ' + this.automation.Name);
                    } catch (Exception e) {
                        System.debug('Error removing "Once" automation from scheduler: ' + e.getMessage());
                    }
                }

                update this.automation;
                System.debug('Updated automation: ' + this.automation.Name);
                System.debug('Next execution time set to: ' + this.automation.Next_Execution_Time__c);
            }

            // Log the batch execution
            Logger.info(
                'Batch completed for automation: ' + (this.automation != null ? this.automation.Name : 'Unknown')
            );
            Logger.info('Records processed: ' + this.recordsProcessed + ', Records failed: ' + this.recordsFailed);
            Logger.saveLog();
        } catch (Exception e) {
            System.debug('Error in batch finish: ' + e.getMessage());
            System.debug('Exception: ' + e.getStackTraceString());
        }
    }

    /**
     * @description Loads the automation with all related records
     */
    private void loadAutomation() {
        try {
            if (this.automationId == null) {
                System.debug('No automation ID provided');
                return;
            }

            List<Communication_Automation__c> automations = [
                SELECT
                    Id,
                    Name,
                    Target_Object__c,
                    Lifecycle_Stage__c,
                    Schedule_Frequency__c,
                    Execution_Time__c,
                    Is_Active__c,
                    Description__c,
                    Where_Clause__c,
                    Last_Execution_Time__c,
                    Next_Execution_Time__c,
                    Included_Agents__c,
                    Excluded_Agents__c,
                    Included_Agencies__c,
                    Excluded_Agencies__c,
                    (
                        SELECT Id, Email_Template__c, Sender_Type__c, Recipient_Type__c, Contact_Field__c
                        FROM Email_Automations__r
                    ),
                    (
                        SELECT Id, SMS_Template__c, Recipient_Type__c, Phone_Field__c, Custom_Message__c
                        FROM SMS_Automations__r
                    ),
                    (
                        SELECT
                            Id,
                            Task_Subject__c,
                            Task_Description__c,
                            Task_Type__c,
                            Task_Priority__c,
                            Assignee_Type__c,
                            Assignee_Field__c
                        FROM Task_Automations__r
                    )
                FROM Communication_Automation__c
                WHERE Id = :this.automationId AND Is_Active__c = TRUE
                LIMIT 1
            ];

            if (!automations.isEmpty()) {
                this.automation = automations[0];
                System.debug('Loaded automation: ' + this.automation.Name);
                System.debug('Included Agents: ' + this.automation.Included_Agents__c);
                System.debug('Excluded Agents: ' + this.automation.Excluded_Agents__c);
                System.debug('Included Agencies: ' + this.automation.Included_Agencies__c);
                System.debug('Excluded Agencies: ' + this.automation.Excluded_Agencies__c);
            } else {
                System.debug('No active automation found for ID: ' + this.automationId);
            }
        } catch (Exception e) {
            System.debug('Error loading automation: ' + e.getMessage());
            System.debug('Exception: ' + e.getStackTraceString());
        }
    }

    /**
     * @description Gets the next execution time from the scheduled job (instance method)
     * @return DateTime The next execution time from the job, or null if not found
     */
    private DateTime getNextExecutionTimeFromJob() {
        try {
            if (this.automation == null) {
                System.debug('Cannot get next execution time: automation is null');
                return null;
            }

            // For "Once" and "On Demand" automations, there's no next execution
            if (
                this.automation.Schedule_Frequency__c == 'Once' ||
                this.automation.Schedule_Frequency__c == 'On Demand'
            ) {
                System.debug('No next execution time for frequency: ' + this.automation.Schedule_Frequency__c);
                return null;
            }

            return getNextExecutionTimeFromJob(this.automation.Id);
        } catch (Exception e) {
            System.debug('Error getting next execution time from job: ' + e.getMessage());
            System.debug('Exception: ' + e.getStackTraceString());
            return null;
        }
    }

    /**
     * @description Gets the next execution time from the scheduled job (static method)
     * @param automationId The ID of the automation
     * @return DateTime The next execution time from the job, or null if not found
     */
    private static DateTime getNextExecutionTimeFromJob(Id automationId) {
        try {
            // Query for the scheduled job for this automation
            String jobNamePattern = 'Communication Automation - % (' + automationId + ')';

            List<CronTrigger> triggers = [
                SELECT Id, NextFireTime, CronJobDetail.Name, State
                FROM CronTrigger
                WHERE CronJobDetail.Name LIKE :jobNamePattern AND State NOT IN ('DELETED', 'COMPLETE', 'ERROR')
                LIMIT 1
            ];

            if (!triggers.isEmpty()) {
                DateTime nextFireTime = triggers[0].NextFireTime;
                System.debug('Found scheduled job: ' + triggers[0].CronJobDetail.Name);
                System.debug('Job state: ' + triggers[0].State);
                System.debug('Next fire time: ' + nextFireTime);
                return nextFireTime;
            } else {
                System.debug('No active scheduled job found for automation: ' + automationId);
                return null;
            }
        } catch (Exception e) {
            System.debug('Error getting next execution time from job: ' + e.getMessage());
            System.debug('Exception: ' + e.getStackTraceString());
            return null;
        }
    }

    /**
     * @description Builds the target query based on automation configuration
     * @return String The SOQL query for target records
     */
    private String buildTargetQuery() {
        if (this.automation == null || String.isBlank(this.automation.Target_Object__c)) {
            return 'SELECT Id FROM Account WHERE Id = null';
        }

        String targetObject = this.automation.Target_Object__c;
        String whereClause = this.automation.Where_Clause__c;

        // Process dynamic date expressions at runtime
        if (String.isNotBlank(whereClause)) {
            whereClause = RI_CommunicationAutomationController.processDynamicDates(whereClause);
        }

        // Build the base query with common fields
        String baseQuery = 'SELECT Id, Name';

        // Add object-specific fields based on target object
        if (targetObject == 'Account') {
            baseQuery += ', Phone, BillingEmail__c, OwnerId';
        } else if (targetObject == 'Contact') {
            baseQuery += ', Email, Phone, AccountId, Account.Name, Account.Phone, Account.OwnerId';
        } else if (targetObject == 'VRNA__Policy__c') {
            baseQuery += ', VRNA__Policy_Number__c, VRNA__Account__c, VRNA__Account__r.Name, VRNA__Account_Manager__c, VRNA__Primary_Producer__c, VRNA__Agency__c, OwnerId';
        } else if (targetObject == 'Task') {
            baseQuery += ', Subject, Description, WhatId, WhoId, Status, Priority, OwnerId';
        } else if (targetObject == 'Call_Log__c') {
            baseQuery += ', Call_Type__c, Call_Outcome__c, Account__c, Account__r.Name, Account__r.OwnerId';
        } else if (targetObject == 'Quote__c') {
            baseQuery += ', Quote_Number__c, Account__c, Account__r.Name, Account__r.OwnerId';
        }

        baseQuery += ' FROM ' + targetObject;

        // Build the WHERE clause with agent and agency filtering
        List<String> whereConditions = new List<String>();

        // Add the original where clause if provided
        if (String.isNotBlank(whereClause)) {
            whereConditions.add('(' + whereClause + ')');
        }

        // Add agent and agency filtering for Policy objects
        if (targetObject == 'VRNA__Policy__c') {
            String agentAgencyFilter = buildAgentAgencyFilter();
            if (String.isNotBlank(agentAgencyFilter)) {
                whereConditions.add('(' + agentAgencyFilter + ')');
            }
        }

        // Combine all conditions
        if (!whereConditions.isEmpty()) {
            baseQuery += ' WHERE ' + String.join(whereConditions, ' AND ');
        }

        System.debug('Built target query: ' + baseQuery);
        return baseQuery;
    }

    /**
     * @description Builds the agent and agency filtering conditions
     * @return String The SOQL filter conditions for agents and agencies
     */
    private String buildAgentAgencyFilter() {
        List<String> conditions = new List<String>();

        // Handle included agents (already formatted with quotes from JS)
        if (String.isNotBlank(this.automation.Included_Agents__c)) {
            conditions.add('VRNA__Primary_Producer__c IN (' + this.automation.Included_Agents__c + ')');
        }

        // Handle excluded agents (already formatted with quotes from JS)
        if (String.isNotBlank(this.automation.Excluded_Agents__c)) {
            conditions.add('VRNA__Primary_Producer__c NOT IN (' + this.automation.Excluded_Agents__c + ')');
        }

        // Handle included agencies (already formatted with quotes from JS)
        if (String.isNotBlank(this.automation.Included_Agencies__c)) {
            conditions.add('VRNA__Agency__c IN (' + this.automation.Included_Agencies__c + ')');
        }

        // Handle excluded agencies (already formatted with quotes from JS)
        if (String.isNotBlank(this.automation.Excluded_Agencies__c)) {
            conditions.add('VRNA__Agency__c NOT IN (' + this.automation.Excluded_Agencies__c + ')');
        }

        return String.join(conditions, ' AND ');
    }

    /**
     * @description Processes a single target record for the automation
     * @param targetRecord The target record to process
     * @param bulkData Map containing pre-queried data
     */
    private void processTargetRecord(sObject targetRecord, Map<String, Object> bulkData) {
        try {
            System.debug('Processing target record: ' + targetRecord.Id);

            // Process email automation if configured
            if (!this.automation.Email_Automations__r.isEmpty()) {
                // Get pre-queried email data from bulkData
                Map<String, Id> orgWideEmailMap = (Map<String, Id>) bulkData.get('orgWideEmailMap');
                Map<Id, User> producerUserMap = (Map<Id, User>) bulkData.get('producerUserMap');
                Map<Id, User> accountManagerUserMap = (Map<Id, User>) bulkData.get('accountManagerUserMap');
                Map<Id, List<Contact>> accountContactsMap = (Map<Id, List<Contact>>) bulkData.get('accountContactsMap');

                processEmailAutomation(
                    targetRecord,
                    orgWideEmailMap,
                    producerUserMap,
                    accountManagerUserMap,
                    accountContactsMap
                );
            }

            // Process SMS automation if configured
            if (!this.automation.SMS_Automations__r.isEmpty()) {
                processSMSAutomation(targetRecord);
            }

            // Process task automation if configured
            if (!this.automation.Task_Automations__r.isEmpty()) {
                processTaskAutomation(targetRecord);
            }
        } catch (Exception e) {
            System.debug('Error processing target record: ' + e.getMessage());
            throw e;
        }
    }

    /**
     * @description Processes email automation for a target record
     * @param targetRecord The target record
     * @param orgWideEmailMap Map of org-wide email addresses
     * @param producerUserMap Map of producer users
     * @param accountManagerUserMap Map of account manager users
     * @param accountContactsMap Map of account IDs to their contacts
     */
    private void processEmailAutomation(
        sObject targetRecord,
        Map<String, Id> orgWideEmailMap,
        Map<Id, User> producerUserMap,
        Map<Id, User> accountManagerUserMap,
        Map<Id, List<Contact>> accountContactsMap
    ) {
        try {
            System.debug('Processing email automation for record: ' + targetRecord.Id);

            // Determine recipient based on automation configuration
            Id recipientId = getEmailRecipient(
                targetRecord,
                this.automation.Email_Automations__r[0],
                accountContactsMap
            ); // Assuming only one email automation for now

            if (recipientId == null) {
                System.debug(
                    'No valid recipient found for email automation: ' + this.automation.Email_Automations__r[0].Id
                );
                return;
            }

            // Create email message
            Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
            email.setTemplateId(this.automation.Email_Automations__r[0].Email_Template__c);
            email.setTargetObjectId(recipientId);
            email.setSaveAsActivity(true);
            email.setWhatId(targetRecord.Id);

            // Set sender based on automation configuration
            Id orgWideEmailId = setEmailSender(
                email,
                this.automation.Email_Automations__r[0],
                targetRecord,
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
            } catch (Exception e) {
                System.debug('Error sending email: ' + e.getMessage());
                Logger.Error('Error sending email: ' + e.getMessage());
                this.recordsFailed++;
            }
        } catch (Exception e) {
            System.debug('Error in processEmailAutomation: ' + e.getMessage());
            System.debug('Exception: ' + e.getStackTraceString());
            Logger.Error('Error in processEmailAutomation: ' + e.getMessage());
            this.recordsFailed++;
        }
    }

    /**
     * @description Determines the email recipient based on automation configuration
     * @param targetRecord The target record
     * @param emailAuto The email automation configuration
     * @param accountContactsMap Map of account IDs to their contacts (optional)
     * @return Id The recipient ID (Contact or User)
     */
    private Id getEmailRecipient(
        sObject targetRecord,
        Email_Automation__c emailAuto,
        Map<Id, List<Contact>> accountContactsMap
    ) {
        try {
            String recipientType = emailAuto.Recipient_Type__c;
            String targetObject = this.automation.Target_Object__c;

            if (recipientType == 'Primary Contact') {
                // Handle different target objects
                if (targetObject == 'Account') {
                    // Use pre-queried contact data
                    List<Contact> contacts = accountContactsMap.get(targetRecord.Id);
                    if (contacts != null && !contacts.isEmpty()) {
                        return contacts[0].Id;
                    }
                } else if (targetObject == 'Contact') {
                    return (Id) targetRecord.get('Id');
                } else if (targetObject == 'VRNA__Policy__c') {
                    // For policy, get the primary contact from the account
                    Id accountId = (Id) targetRecord.get('VRNA__Account__c');
                    if (accountId != null) {
                        // Use pre-queried contact data
                        List<Contact> contacts = accountContactsMap.get(accountId);
                        if (contacts != null && !contacts.isEmpty()) {
                            return contacts[0].Id;
                        }
                    }
                }
            } else if (recipientType == 'Primary Producer') {
                // Get primary producer from policy
                if (targetObject == 'VRNA__Policy__c') {
                    Id producerId = (Id) targetRecord.get('VRNA__Primary_Producer__c');
                    if (producerId != null) {
                        return producerId; // Return User ID
                    }
                }
            } else if (recipientType == 'Account Manager') {
                // Get account manager from policy
                if (targetObject == 'VRNA__Policy__c') {
                    Id accountManagerId = (Id) targetRecord.get('VRNA__Account_Manager__c');
                    if (accountManagerId != null) {
                        return accountManagerId; // Return User ID
                    }
                }
            } else if (recipientType == 'Owner') {
                return (Id) targetRecord.get('OwnerId');
            } else if (recipientType == 'Custom Field' && String.isNotBlank(emailAuto.Contact_Field__c)) {
                // Handle custom field - could be a direct contact ID or a relationship field
                Object contactValue = targetRecord.get(emailAuto.Contact_Field__c);
                if (contactValue != null) {
                    return (Id) contactValue;
                }
            }

            return null;
        } catch (Exception e) {
            System.debug('Error determining email recipient: ' + e.getMessage());
            return null;
        }
    }

    /**
     * @description Sets the email sender based on automation configuration
     * @param email The email message to configure
     * @param emailAuto The email automation configuration
     * @param targetRecord The target record
     * @param orgWideEmailMap Map of org-wide email addresses
     * @param producerUserMap Map of producer users
     * @param accountManagerUserMap Map of account manager users
     * @return Id The org-wide email address ID if set
     */
    private Id setEmailSender(
        Messaging.SingleEmailMessage email,
        Email_Automation__c emailAuto,
        sObject targetRecord,
        Map<String, Id> orgWideEmailMap,
        Map<Id, User> producerUserMap,
        Map<Id, User> accountManagerUserMap
    ) {
        try {
            String senderType = emailAuto.Sender_Type__c;
            String targetObject = this.automation.Target_Object__c;

            if (senderType == 'DoNotReply') {
                // Use donotreply@renegadeinsurance.com org-wide email
                return orgWideEmailMap.get('donotreply@renegadeinsurance.com');
            } else if (senderType == 'PrimaryProducer') {
                // Get producer email from target record and use as org-wide email
                if (targetObject == 'VRNA__Policy__c') {
                    Id producerId = (Id) targetRecord.get('VRNA__Primary_Producer__c');
                    if (producerId != null && producerUserMap.containsKey(producerId)) {
                        User producer = producerUserMap.get(producerId);
                        return orgWideEmailMap.get(producer.Email);
                    }
                } else if (targetObject == 'Account') {
                    // For Account, get producer from related policies
                    if (targetRecord.getSObjects('VRNA__Policies__r') != null) {
                        for (sObject policy : targetRecord.getSObjects('VRNA__Policies__r')) {
                            Id producerId = (Id) policy.get('VRNA__Primary_Producer__c');
                            if (producerId != null && producerUserMap.containsKey(producerId)) {
                                User producer = producerUserMap.get(producerId);
                                return orgWideEmailMap.get(producer.Email);
                            }
                        }
                    }
                }
            } else if (senderType == 'AccountManager') {
                // Get account manager email from target record and use as org-wide email
                if (targetObject == 'VRNA__Policy__c') {
                    Id accountManagerId = (Id) targetRecord.get('VRNA__Account_Manager__c');
                    if (accountManagerId != null && accountManagerUserMap.containsKey(accountManagerId)) {
                        User accountManager = accountManagerUserMap.get(accountManagerId);
                        return orgWideEmailMap.get(accountManager.Email);
                    }
                } else if (targetObject == 'Account') {
                    // For Account, get account manager from related policies
                    if (targetRecord.getSObjects('VRNA__Policies__r') != null) {
                        for (sObject policy : targetRecord.getSObjects('VRNA__Policies__r')) {
                            Id accountManagerId = (Id) policy.get('VRNA__Account_Manager__c');
                            if (accountManagerId != null && accountManagerUserMap.containsKey(accountManagerId)) {
                                User accountManager = accountManagerUserMap.get(accountManagerId);
                                return orgWideEmailMap.get(accountManager.Email);
                            }
                        }
                    }
                }
            } else if (senderType == 'Owner') {
                // Get owner email from target record and use as org-wide email
                Id ownerId = (Id) targetRecord.get('OwnerId');
                if (ownerId != null) {
                    // Get the owner user
                    User owner = [SELECT Id, Email FROM User WHERE Id = :ownerId LIMIT 1];
                    if (owner != null && String.isNotBlank(owner.Email)) {
                        return orgWideEmailMap.get(owner.Email);
                    }
                }
            } else if (senderType == 'Producer') {
                // Get producer email from target record
                if (targetObject == 'VRNA__Policy__c') {
                    Id producerId = (Id) targetRecord.get('VRNA__Primary_Producer__c');
                    if (producerId != null && producerUserMap.containsKey(producerId)) {
                        User producer = producerUserMap.get(producerId);
                        email.setReplyTo(producer.Email);
                        // Still use org-wide email as sender for consistency
                        return orgWideEmailMap.get('donotreply@renegadeinsurance.com');
                    }
                } else if (targetObject == 'Account') {
                    // For Account, get producer from related policies
                    if (targetRecord.getSObjects('VRNA__Policies__r') != null) {
                        for (sObject policy : targetRecord.getSObjects('VRNA__Policies__r')) {
                            Id producerId = (Id) policy.get('VRNA__Primary_Producer__c');
                            if (producerId != null && producerUserMap.containsKey(producerId)) {
                                User producer = producerUserMap.get(producerId);
                                email.setReplyTo(producer.Email);
                                // Still use org-wide email as sender for consistency
                                return orgWideEmailMap.get('donotreply@renegadeinsurance.com');
                            }
                        }
                    }
                }
            } else if (senderType == 'Account Manager') {
                // Get account manager email from target record
                if (targetObject == 'VRNA__Policy__c') {
                    Id accountManagerId = (Id) targetRecord.get('VRNA__Account_Manager__c');
                    if (accountManagerId != null && accountManagerUserMap.containsKey(accountManagerId)) {
                        User accountManager = accountManagerUserMap.get(accountManagerId);
                        email.setReplyTo(accountManager.Email);
                        // Still use org-wide email as sender for consistency
                        return orgWideEmailMap.get('donotreply@renegadeinsurance.com');
                    }
                } else if (targetObject == 'Account') {
                    // For Account, get account manager from related policies
                    if (targetRecord.getSObjects('VRNA__Policies__r') != null) {
                        for (sObject policy : targetRecord.getSObjects('VRNA__Policies__r')) {
                            Id accountManagerId = (Id) policy.get('VRNA__Account_Manager__c');
                            if (accountManagerId != null && accountManagerUserMap.containsKey(accountManagerId)) {
                                User accountManager = accountManagerUserMap.get(accountManagerId);
                                email.setReplyTo(accountManager.Email);
                                // Still use org-wide email as sender for consistency
                                return orgWideEmailMap.get('donotreply@renegadeinsurance.com');
                            }
                        }
                    }
                }
            }

            // Default to org-wide email
            return orgWideEmailMap.get('donotreply@renegadeinsurance.com');
        } catch (Exception e) {
            System.debug('Error setting email sender: ' + e.getMessage());
            return orgWideEmailMap.get('donotreply@renegadeinsurance.com');
        }
    }

    /**
     * @description Processes SMS automation for a target record
     * @param targetRecord The target record
     */
    private void processSMSAutomation(sObject targetRecord) {
        // TODO: Implement SMS sending logic
        System.debug('Processing SMS automation for record: ' + targetRecord.Id);
        for (SMS_Automation__c smsAuto : this.automation.SMS_Automations__r) {
            System.debug('SMS automation: ' + smsAuto.Id + ' - Template: ' + smsAuto.SMS_Template__c);
        }
    }

    /**
     * @description Processes task automation for a target record
     * @param targetRecord The target record
     */
    private void processTaskAutomation(sObject targetRecord) {
        // TODO: Implement task creation logic
        System.debug('Processing task automation for record: ' + targetRecord.Id);
        for (Task_Automation__c taskAuto : this.automation.Task_Automations__r) {
            System.debug('Task automation: ' + taskAuto.Id + ' - Subject: ' + taskAuto.Task_Subject__c);
        }
    }

    /**
     * @description Schedules an automation based on its frequency and execution time
     * @param automation The automation to schedule
     * @return String The job ID if successful, null otherwise
     */
    public static String scheduleAutomation(Communication_Automation__c automation) {
        try {
            System.debug('=== SCHEDULING AUTOMATION ===');
            System.debug('Automation Name: ' + automation.Name);
            System.debug('Automation ID: ' + automation.Id);
            System.debug('Schedule Frequency: ' + automation.Schedule_Frequency__c);
            System.debug('Execution Time: ' + automation.Execution_Time__c);
            System.debug('Is Active: ' + automation.Is_Active__c);

            if (automation == null || automation.Execution_Time__c == null) {
                System.debug('Cannot schedule automation: missing execution time');
                return null;
            }

            // Special handling for "Once" automations with past execution times
            if (automation.Schedule_Frequency__c == 'Once') {
                DateTime now = DateTime.now();
                if (automation.Execution_Time__c <= now) {
                    System.debug('ERROR: Cannot schedule "Once" automation for past time');
                    System.debug('Execution time: ' + automation.Execution_Time__c);
                    System.debug('Current time: ' + now);
                    throw new AuraHandledException(
                        'Cannot schedule "Once" automation for past time. Please set a future execution time.'
                    );
                }
            }

            // Remove any existing schedule for this automation
            System.debug('Removing any existing schedule for automation: ' + automation.Id);
            removeAutomationSchedule(automation.Id);

            // Create the cron expression based on frequency and execution time
            String cronExpression = buildCronExpression(automation);

            if (String.isBlank(cronExpression)) {
                System.debug('Could not build cron expression for automation: ' + automation.Name);
                if (automation.Schedule_Frequency__c == 'Once') {
                    throw new AuraHandledException(
                        'Could not schedule "Once" automation. Please check the execution time.'
                    );
                }
                return null;
            }

            // Schedule the job
            String jobName = 'Communication Automation - ' + automation.Name + ' (' + automation.Id + ')';
            System.debug('Scheduling job with name: ' + jobName);
            System.debug('Cron expression: ' + cronExpression);

            String jobId = System.schedule(jobName, cronExpression, new RI_CommAutomationScheduler(automation.Id));

            // Set the initial next execution time from the scheduled job
            if (automation.Schedule_Frequency__c != 'Once' && automation.Schedule_Frequency__c != 'On Demand') {
                automation.Next_Execution_Time__c = getNextExecutionTimeFromJob(automation.Id);
                update automation;
                System.debug('Set initial next execution time: ' + automation.Next_Execution_Time__c);
            }

            System.debug('Successfully scheduled automation: ' + automation.Name + ' with job ID: ' + jobId);
            System.debug('=== END SCHEDULING AUTOMATION ===');
            return jobId;
        } catch (Exception e) {
            System.debug('Error scheduling automation ' + automation.Id + ': ' + e.getMessage());
            System.debug('Exception: ' + e.getStackTraceString());
            if (e instanceof AuraHandledException) {
                throw e;
            }
            return null;
        }
    }

    /**
     * @description Removes the schedule for a specific automation
     * @param automationId The ID of the automation
     */
    public static void removeAutomationSchedule(Id automationId) {
        try {
            String jobNamePattern = 'Communication Automation - % (' + automationId + ')';

            // Get all jobs for this automation regardless of state
            List<CronTrigger> existingJobs = [
                SELECT Id, CronJobDetail.Name, State, CronJobDetailId
                FROM CronTrigger
                WHERE CronJobDetail.Name LIKE :jobNamePattern
            ];

            System.debug('Found ' + existingJobs.size() + ' jobs to remove for automation: ' + automationId);

            for (CronTrigger job : existingJobs) {
                try {
                    // Abort the job (this will hard delete it)
                    System.abortJob(job.Id);
                    System.debug('Successfully aborted job: ' + job.CronJobDetail.Name + ' (State: ' + job.State + ')');
                } catch (Exception abortException) {
                    System.debug('Error aborting job ' + job.Id + ': ' + abortException.getMessage());
                }
            }

            // Note: CronJobDetail records are automatically cleaned up by Salesforce
            // when all associated CronTrigger records are removed
        } catch (Exception e) {
            System.debug('Error removing schedule for automation ' + automationId + ': ' + e.getMessage());
            System.debug('Exception: ' + e.getStackTraceString());
        }
    }

    /**
     * @description Force cleanup of all "Once" automation jobs that have been executed
     * This method can be called to clean up any stuck jobs
     */
    public static void cleanupExecutedOnceAutomations() {
        try {
            // Get all "Once" automations that have been executed
            List<Communication_Automation__c> executedOnceAutomations = [
                SELECT Id, Name, Last_Execution_Time__c
                FROM Communication_Automation__c
                WHERE Schedule_Frequency__c = 'Once' AND Last_Execution_Time__c != NULL AND Is_Active__c = FALSE
            ];

            System.debug('Found ' + executedOnceAutomations.size() + ' executed "Once" automations to cleanup');

            for (Communication_Automation__c automation : executedOnceAutomations) {
                removeAutomationSchedule(automation.Id);
            }
        } catch (Exception e) {
            System.debug('Error during cleanup of executed "Once" automations: ' + e.getMessage());
            System.debug('Exception: ' + e.getStackTraceString());
        }
    }

    /**
     * @description Builds a cron expression based on automation frequency and execution time
     * @param automation The automation configuration
     * @return String The cron expression
     */
    private static String buildCronExpression(Communication_Automation__c automation) {
        if (automation.Execution_Time__c == null) {
            System.debug('Cannot build cron expression: Execution_Time__c is null for automation: ' + automation.Name);
            return null;
        }

        Integer hour = automation.Execution_Time__c.hour();
        Integer minute = automation.Execution_Time__c.minute();

        System.debug('Building cron expression for automation: ' + automation.Name);
        System.debug('  - Frequency: ' + automation.Schedule_Frequency__c);
        System.debug('  - Execution Time: ' + automation.Execution_Time__c);
        System.debug('  - Hour: ' + hour + ', Minute: ' + minute);

        if (automation.Schedule_Frequency__c == 'Once') {
            // For "Once" frequency, we need to schedule it for the specific date and time
            Integer year = automation.Execution_Time__c.year();
            Integer month = automation.Execution_Time__c.month();
            Integer day = automation.Execution_Time__c.day();

            // Check if the execution time is in the future
            DateTime now = DateTime.now();
            if (automation.Execution_Time__c <= now) {
                System.debug(
                    '  - ERROR: "Once" automation execution time is in the past or present: ' +
                    automation.Execution_Time__c
                );
                System.debug('  - Current time: ' + now);
                System.debug('  - Cannot schedule "Once" automation for past time');
                return null;
            }

            String cronExpression = '0 ' + minute + ' ' + hour + ' ' + day + ' ' + month + ' ? ' + year;
            System.debug('  - "Once" cron expression: ' + cronExpression);
            System.debug('  - Execution time is in the future, scheduling is valid');
            return cronExpression;
        } else if (automation.Schedule_Frequency__c == 'Daily') {
            // Run every day at the specified time
            String cronExpression = '0 ' + minute + ' ' + hour + ' * * ?';
            System.debug('  - "Daily" cron expression: ' + cronExpression);
            return cronExpression;
        } else if (automation.Schedule_Frequency__c == 'Weekly') {
            // Run once per week on the same day of week
            // For now, run every day. Can be enhanced to check specific day
            String cronExpression = '0 ' + minute + ' ' + hour + ' * * ?';
            System.debug('  - "Weekly" cron expression: ' + cronExpression);
            return cronExpression;
        } else if (automation.Schedule_Frequency__c == 'Monthly') {
            // Run once per month on the same day
            Integer day = automation.Execution_Time__c.day();
            String cronExpression = '0 ' + minute + ' ' + hour + ' ' + day + ' * ?';
            System.debug('  - "Monthly" cron expression: ' + cronExpression);
            return cronExpression;
        } else if (automation.Schedule_Frequency__c == 'On Demand') {
            // On demand automations are not scheduled
            System.debug('  - "On Demand" automation - no scheduling required');
            return null;
        }

        System.debug('Unknown frequency: ' + automation.Schedule_Frequency__c);
        return null;
    }

    /**
     * @description Retrieves and formats status information for all scheduled jobs
     * @return List<String> List of formatted status messages
     */
    @AuraEnabled
    public static List<String> getScheduleStatus() {
        List<String> statusList = new List<String>();

        try {
            System.debug('=== GETTING SCHEDULE STATUS ===');

            // Get all active automations to check their status
            Map<Id, Communication_Automation__c> automationMap = new Map<Id, Communication_Automation__c>(
                [
                    SELECT Id, Name, Schedule_Frequency__c, Last_Execution_Time__c, Is_Active__c
                    FROM Communication_Automation__c
                ]
            );

            System.debug('Found ' + automationMap.size() + ' automations in database');
            for (Communication_Automation__c automation : automationMap.values()) {
                System.debug(
                    'Automation: ' +
                        automation.Name +
                        ' | Frequency: ' +
                        automation.Schedule_Frequency__c +
                        ' | Is Active: ' +
                        automation.Is_Active__c +
                        ' | Last Execution: ' +
                        automation.Last_Execution_Time__c
                );
            }

            List<CronTrigger> triggers = [
                SELECT Id, CronJobDetail.Name, CronJobDetail.JobType, State, NextFireTime, PreviousFireTime
                FROM CronTrigger
                WHERE
                    CronJobDetail.Name LIKE '%Communication Automation%'
                    AND State NOT IN ('DELETED', 'COMPLETE', 'ERROR')
                ORDER BY NextFireTime ASC
            ];

            System.debug('Found ' + triggers.size() + ' cron triggers');
            for (CronTrigger ct : triggers) {
                System.debug(
                    'Trigger: ' + ct.CronJobDetail.Name + ' | State: ' + ct.State + ' | Next Fire: ' + ct.NextFireTime
                );
            }

            if (triggers.isEmpty()) {
                statusList.add('No active schedules found');
            } else {
                for (CronTrigger ct : triggers) {
                    // Extract automation ID from job name
                    String jobName = ct.CronJobDetail.Name;
                    Id automationId = extractAutomationIdFromJobName(jobName);

                    System.debug('Processing trigger: ' + jobName + ' | Extracted ID: ' + automationId);

                    // Skip if we can't find the automation or if it's a "Once" automation that has been executed
                    if (automationId != null && automationMap.containsKey(automationId)) {
                        Communication_Automation__c automation = automationMap.get(automationId);

                        System.debug(
                            'Found automation: ' +
                                automation.Name +
                                ' | Frequency: ' +
                                automation.Schedule_Frequency__c +
                                ' | Is Active: ' +
                                automation.Is_Active__c +
                                ' | Last Execution: ' +
                                automation.Last_Execution_Time__c
                        );

                        // Skip "Once" automations that have already been executed
                        if (automation.Schedule_Frequency__c == 'Once' && automation.Last_Execution_Time__c != null) {
                            System.debug('Skipping "Once" automation that has been executed: ' + automation.Name);
                            continue;
                        }

                        // Skip inactive automations
                        if (!automation.Is_Active__c) {
                            System.debug('Skipping inactive automation: ' + automation.Name);
                            continue;
                        }

                        System.debug('Including automation in status: ' + automation.Name);
                    } else {
                        System.debug('Could not find automation for ID: ' + automationId);
                    }

                    String status = String.format(
                        'Job: {0} | State: {1} | Next Run: {2}',
                        new List<String>{
                            ct.CronJobDetail.Name,
                            ct.State,
                            ct.NextFireTime != null ? ct.NextFireTime.format() : 'N/A'
                        }
                    );
                    statusList.add(status);
                }
            }

            // If no valid schedules found after filtering
            if (statusList.isEmpty()) {
                statusList.add('No active schedules found');
            }

            System.debug('Final status list size: ' + statusList.size());
            System.debug('=== END GETTING SCHEDULE STATUS ===');
        } catch (Exception e) {
            System.debug('Error retrieving schedule status: ' + e.getMessage());
            statusList.add('Error retrieving schedule status: ' + e.getMessage());
        }

        return statusList;
    }

    /**
     * @description Extracts automation ID from job name
     * @param jobName The job name in format "Communication Automation - Name (Id)"
     * @return Id The automation ID
     */
    private static Id extractAutomationIdFromJobName(String jobName) {
        try {
            // Job name format: "Communication Automation - Name (Id)"
            Integer startIndex = jobName.lastIndexOf('(');
            Integer endIndex = jobName.lastIndexOf(')');

            if (startIndex != -1 && endIndex != -1 && endIndex > startIndex) {
                String idString = jobName.substring(startIndex + 1, endIndex);
                return Id.valueOf(idString);
            }
        } catch (Exception e) {
            System.debug('Error extracting automation ID from job name: ' + jobName + ' - ' + e.getMessage());
        }

        return null;
    }

    /**
     * @description Reschedules all active automations
     * This is useful for bulk updates or system maintenance
     */
    public static void rescheduleAllAutomations() {
        try {
            List<Communication_Automation__c> activeAutomations = [
                SELECT Id, Name, Schedule_Frequency__c, Execution_Time__c, Is_Active__c
                FROM Communication_Automation__c
                WHERE
                    Is_Active__c = TRUE
                    AND Execution_Time__c != NULL
                    AND Schedule_Frequency__c NOT IN ('On Demand', 'Once')
            ];

            System.debug('Rescheduling ' + activeAutomations.size() + ' automations');

            for (Communication_Automation__c automation : activeAutomations) {
                scheduleAutomation(automation);
            }
        } catch (Exception e) {
            System.debug('Error rescheduling automations: ' + e.getMessage());
            System.debug('Exception: ' + e.getStackTraceString());
        }
    }
}
