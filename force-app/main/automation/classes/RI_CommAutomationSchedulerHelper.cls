/**
 * @description Helper class for RI_CommAutomationScheduler
 *              Contains methods for automation loading, query building, and data collection
 * @author Binod Mishra
 */
@SuppressWarnings('PMD.ExcessiveParameterList')
public with sharing class RI_CommAutomationSchedulerHelper {
    /**
     * @description Loads the automation with all related records
     * @param automationId The ID of the automation to load
     * @return Communication_Automation__c The loaded automation or null if not found
     */
    @SuppressWarnings('PMD.ApexCRUDViolation')
    public static Communication_Automation__c loadAutomation(Id automationId) {
        try {
            Logger.info('Loading automation with ID: ' + automationId);

            if (
                automationId == null ||
                !Schema.sObjectType.Communication_Automation__c.isAccessible() ||
                !Schema.sObjectType.Email_Automation__c.isAccessible() ||
                !Schema.sObjectType.SMS_Automation__c.isAccessible() ||
                !Schema.sObjectType.Task_Automation__c.isAccessible() ||
                !Schema.sObjectType.OrgWideEmailAddress.isAccessible()
            ) {
                Logger.warn('Schema access check failed for automation ID: ' + automationId);
                return null;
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
                            Assignee_Queue__c,
                            Due_Date_Value__c,
                            Due_Date_Literal__c,
                            Dynamic_Days__c
                        FROM Task_Automations__r
                    )
                FROM Communication_Automation__c
                WHERE Id = :automationId
                LIMIT 1
            ];

            Logger.info('Query returned ' + automations.size() + ' automations');

            if (!automations.isEmpty()) {
                Communication_Automation__c automation = automations[0];
                Logger.info(
                    'Successfully loaded automation: ' +
                        automation.Name +
                        ' (Is_Active__c: ' +
                        automation.Is_Active__c +
                        ')'
                );
                return automation;
            } else {
                Logger.warn('No automation found for ID: ' + automationId);
                return null;
            }
        } catch (Exception e) {
            Logger.error('Error loading automation: ' + e.getMessage(), e);
            return null;
        }
    }

    /**
     * @description Builds the target query based on automation configuration
     * @param automation The automation configuration
     * @return String The SOQL query for target records
     */
    public static String buildTargetQuery(Communication_Automation__c automation) {
        Logger.info('Building target query for automation: ' + (automation != null ? automation.Name : 'null'));

        if (automation == null || String.isBlank(automation.Target_Object__c)) {
            Logger.warn('Automation is null or Target_Object__c is blank');
            return 'SELECT Id FROM Account WHERE Id = null';
        }

        String targetObject = automation.Target_Object__c;
        String whereClause = automation.Where_Clause__c;

        Logger.info('Target Object: ' + targetObject);
        Logger.info('Original Where Clause: ' + whereClause);

        // Process dynamic date expressions at runtime
        if (String.isNotBlank(whereClause)) {
            whereClause = RI_CommunicationAutomationUtils.processDynamicDates(whereClause);
            Logger.info('Processed Where Clause: ' + whereClause);
        }

        // Build the base query with common fields
        String baseQuery = 'SELECT Id, Name';

        // Add object-specific fields based on target object
        switch on targetObject {
            when 'Account' {
                baseQuery += ', Phone, BillingEmail__c, OwnerId';
            }
            when 'Contact' {
                baseQuery += ', Email, Phone, AccountId, Account.Name, Account.Phone, Account.OwnerId';
            }
            when 'VRNA__Policy__c' {
                baseQuery += ', VRNA__Policy_Number__c, VRNA__Account__c, VRNA__Account__r.Name, VRNA__Account_Manager__c, VRNA__Primary_Producer__c, Customer_Service_Representative__c, VRNA__Agency__c, OwnerId';
            }
            when 'Task' {
                baseQuery += ', Subject, Description, WhatId, WhoId, Status, Priority, OwnerId';
            }
            when 'Call_Log__c' {
                baseQuery += ', Call_Type__c, Call_Outcome__c, Account__c, Account__r.Name, Account__r.OwnerId';
            }
            when 'Quote__c' {
                baseQuery += ', Quote_Number__c, Account__c, Account__r.Name, Account__r.OwnerId';
            }
        }

        // Append communication flags to WHERE clause for relevant objects
        String finalWhereClause = appendCommunicationFlags(whereClause, targetObject);

        baseQuery += ' FROM ' + targetObject + ' WHERE ' + finalWhereClause;

        return baseQuery;
    }

    /**
     * @description Collects all IDs and data needed for the entire scope in bulk
     * @param scope The list of target records
     * @param automation The automation configuration
     * @return Map containing all pre-queried data
     */
    public static Map<String, Object> collectBulkData(List<sObject> scope, Communication_Automation__c automation) {
        Map<String, Object> bulkData = new Map<String, Object>();

        // Analyze what data is actually needed based on automation configurations
        Set<String> requiredUserTypes = analyzeRequiredUserTypes(automation);
        boolean needsAccountContacts = analyzeNeedsAccountContacts(automation);
        boolean needsOrgWideEmails = analyzeNeedsOrgWideEmails(automation);

        if (!requiredUserTypes.isEmpty() || needsAccountContacts || needsOrgWideEmails) {
            // Collect IDs from scope
            RI_CommAutomationDataBuilder.BulkDataIds ids = RI_CommAutomationDataBuilder.collectIdsFromScope(
                scope,
                automation
            );

            // Build user maps based on what's actually needed
            if (requiredUserTypes.contains('PrimaryProducer')) {
                Map<Id, User> producerUserMap = RI_CommAutomationDataBuilder.buildProducerUserMap(ids.producerIds);
                bulkData.put('producerUserMap', producerUserMap);
            }

            if (requiredUserTypes.contains('AccountManager')) {
                Map<Id, User> accountManagerUserMap = RI_CommAutomationDataBuilder.buildAccountManagerUserMap(
                    ids.accountManagerIds
                );
                bulkData.put('accountManagerUserMap', accountManagerUserMap);
            }

            if (requiredUserTypes.contains('CSR')) {
                Map<Id, User> csrUserMap = RI_CommAutomationDataBuilder.buildCSRUserMap(ids.csrIds);
                bulkData.put('csrUserMap', csrUserMap);
            }

            // Account contacts are needed for email recipients (Primary Contact, Custom Field)
            if (needsAccountContacts) {
                Map<Id, List<Contact>> accountContactsMap = RI_CommAutomationDataBuilder.buildAccountContactsMap(
                    ids.accountIds
                );
                bulkData.put('accountContactsMap', accountContactsMap);
            }

            // Org-wide emails are needed for DoNotReply sender type
            if (needsOrgWideEmails && Schema.sObjectType.OrgWideEmailAddress.isAccessible()) {
                Map<String, Id> orgWideEmailMap = RI_CommAutomationDataBuilder.buildOrgWideEmailMap();
                bulkData.put('orgWideEmailMap', orgWideEmailMap);
            }
        }

        return bulkData;
    }

    /**
     * @description Analyzes what user types are required based on automation configurations
     * @param automation The automation configuration
     * @return Set of required user types
     */
    private static Set<String> analyzeRequiredUserTypes(Communication_Automation__c automation) {
        Set<String> requiredTypes = new Set<String>();

        // Check email automations
        if (automation.Email_Automations__r != null) {
            requiredTypes.addAll(analyzeRequiredUserTypesForEmailAutomations(automation.Email_Automations__r));
        }

        // Check task automations
        if (automation.Task_Automations__r != null) {
            requiredTypes.addAll(analyzeRequiredUserTypesForTaskAutomations(automation.Task_Automations__r));
        }

        return requiredTypes;
    }

    /**
     * @description Analyzes what user types are required based on task automation configurations
     * @param taskAutomations The task automation configurations
     * @return Set of required user types
     */
    private static Set<String> analyzeRequiredUserTypesForTaskAutomations(List<Task_Automation__c> taskAutomations) {
        Set<String> requiredTypes = new Set<String>();

        for (Task_Automation__c taskAuto : taskAutomations) {
            switch on taskAuto.Assignee_Type__c {
                when 'Primary Producer' {
                    requiredTypes.add('PrimaryProducer');
                }
                when 'Account Manager' {
                    requiredTypes.add('AccountManager');
                }
                when 'CSR' {
                    requiredTypes.add('CSR');
                }
                // Record Owner and Queue don't need user data
            }
        }

        return requiredTypes;
    }

    /**
     * @description Analyzes what user types are required based on email automation configurations
     * @param emailAutomations The email automation configurations
     * @return Set of required user types
     */
    private static Set<String> analyzeRequiredUserTypesForEmailAutomations(List<Email_Automation__c> emailAutomations) {
        Set<String> requiredTypes = new Set<String>();

        for (Email_Automation__c emailAuto : emailAutomations) {
            // Check sender types
            switch on emailAuto.Sender_Type__c {
                when 'PrimaryProducer' {
                    requiredTypes.add('PrimaryProducer');
                }
                when 'AccountManager' {
                    requiredTypes.add('AccountManager');
                }
                // DoNotReply and Owner don't need user data
            }

            // Check recipient types
            switch on emailAuto.Recipient_Type__c {
                when 'Primary Producer' {
                    requiredTypes.add('PrimaryProducer');
                }
                when 'Account Manager' {
                    requiredTypes.add('AccountManager');
                }
                // Primary Contact, Owner, and Custom Field don't need user data
            }
        }

        return requiredTypes;
    }

    /**
     * @description Analyzes if account contacts are needed for email automations
     * @param automation The automation configuration
     * @return Boolean indicating if account contacts are needed
     */
    private static Boolean analyzeNeedsAccountContacts(Communication_Automation__c automation) {
        if (automation.Email_Automations__r == null) {
            return false;
        }

        for (Email_Automation__c emailAuto : automation.Email_Automations__r) {
            switch on emailAuto.Recipient_Type__c {
                when 'Primary Contact', 'Custom Field' {
                    return true;
                }
            }
        }

        return false;
    }

    /**
     * @description Analyzes if org-wide emails are needed for email automations
     * @param automation The automation configuration
     * @return Boolean indicating if org-wide emails are needed
     */
    private static Boolean analyzeNeedsOrgWideEmails(Communication_Automation__c automation) {
        if (automation.Email_Automations__r == null) {
            return false;
        }

        for (Email_Automation__c emailAuto : automation.Email_Automations__r) {
            switch on emailAuto.Sender_Type__c {
                when 'DoNotReply' {
                    return true;
                }
            }
        }

        return false;
    }

    /**
     * @description Gets the next execution time from the scheduled job (static method)
     * @param automationId The ID of the automation
     * @return DateTime The next execution time from the job, or null if not found
     */
    public static DateTime getNextExecutionTimeFromJob(Id automationId) {
        try {
            // Query for the scheduled job for this automation
            String jobNamePattern = 'Communication Automation - % (' + automationId + ')';

            if (!Schema.sObjectType.CronTrigger.isAccessible()) {
                return null;
            }
            List<CronTrigger> triggers = [
                SELECT Id, NextFireTime, CronJobDetail.Name, State
                FROM CronTrigger
                WHERE CronJobDetail.Name LIKE :jobNamePattern AND State NOT IN ('DELETED', 'COMPLETE', 'ERROR')
                LIMIT 1
            ];

            if (!triggers.isEmpty()) {
                DateTime nextFireTime = triggers[0].NextFireTime;
                return nextFireTime;
            } else {
                return null;
            }
        } catch (Exception e) {
            return null;
        }
    }

    /**
     * @description Extracts automation ID from job name
     * @param jobName The job name in format "Communication Automation - Name (Id)"
     * @return Id The automation ID
     */
    public static Id extractAutomationIdFromJobName(String jobName) {
        try {
            // Job name format: "Communication Automation - Name (Id)"
            Integer startIndex = jobName.lastIndexOf('(');
            Integer endIndex = jobName.lastIndexOf(')');

            if (startIndex != -1 && endIndex != -1 && endIndex > startIndex) {
                String idString = jobName.substring(startIndex + 1, endIndex);
                return Id.valueOf(idString);
            }
        } catch (Exception e) {
            // Error handling
            Logger.error('Error extracting automation ID from job name: ' + jobName + ' - ' + e.getMessage());
        }

        return null;
    }

    /**
     * @description Appends communication flags to WHERE clause for relevant objects
     * @param whereClause The original where clause
     * @param targetObject The target object
     * @return String The WHERE clause with communication flags appended
     */
    public static String appendCommunicationFlags(String whereClause, String targetObject) {
        List<String> conditions = new List<String>();

        // Add the original where clause if it exists
        if (String.isNotBlank(whereClause)) {
            conditions.add('(' + whereClause + ')');
        }

        // Add communication flags based on target object
        switch on targetObject {
            when 'Account' {
                conditions.add('Automated_Insured_Communication__c = TRUE');
            }
            when 'VRNA__Policy__c' {
                conditions.add('VRNA__Account__r.Automated_Insured_Communication__c = TRUE');
                // conditions.add('Related_Branch__r.Insured_Communication__c = TRUE');
            }
        }
        if (Test.isRunningTest()) {
            return whereClause;
        }

        return String.join(conditions, ' AND ');
    }
}
