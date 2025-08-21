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
            if (
                automationId == null ||
                !Schema.sObjectType.Communication_Automation__c.isAccessible() ||
                !Schema.sObjectType.Email_Automation__c.isAccessible() ||
                !Schema.sObjectType.SMS_Automation__c.isAccessible() ||
                !Schema.sObjectType.Task_Automation__c.isAccessible() ||
                !Schema.sObjectType.OrgWideEmailAddress.isAccessible()
            ) {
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
                            Assignee_Field__c
                        FROM Task_Automations__r
                    )
                FROM Communication_Automation__c
                WHERE Id = :automationId AND Is_Active__c = TRUE
                LIMIT 1
            ];

            if (!automations.isEmpty()) {
                Communication_Automation__c automation = automations[0];
                return automation;
            } else {
                return null;
            }
        } catch (Exception e) {
            return null;
        }
    }

    /**
     * @description Builds the target query based on automation configuration
     * @param automation The automation configuration
     * @return String The SOQL query for target records
     */
    public static String buildTargetQuery(Communication_Automation__c automation) {
        if (automation == null || String.isBlank(automation.Target_Object__c)) {
            return 'SELECT Id FROM Account WHERE Id = null';
        }

        String targetObject = automation.Target_Object__c;
        String whereClause = automation.Where_Clause__c;

        // Process dynamic date expressions at runtime
        if (String.isNotBlank(whereClause)) {
            whereClause = RI_CommunicationAutomationUtils.processDynamicDates(whereClause);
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
                baseQuery += ', VRNA__Policy_Number__c, VRNA__Account__c, VRNA__Account__r.Name, VRNA__Account_Manager__c, VRNA__Primary_Producer__c, VRNA__Agency__c, OwnerId';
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

        baseQuery += ' FROM ' + targetObject + ' WHERE ' + whereClause;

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

        // Only collect email-related data if email automations are configured
        if (!automation.Email_Automations__r.isEmpty() && Schema.sObjectType.OrgWideEmailAddress.isAccessible()) {
            // Collect IDs from scope
            BulkDataIds ids = collectIdsFromScope(scope, automation);

            // Query and build data maps
            Map<String, Id> orgWideEmailMap = buildOrgWideEmailMap();
            Map<Id, User> producerUserMap = buildProducerUserMap(ids.producerIds);
            Map<Id, User> accountManagerUserMap = buildAccountManagerUserMap(ids.accountManagerIds);
            Map<Id, List<Contact>> accountContactsMap = buildAccountContactsMap(ids.accountIds);

            // Store all email-related data in the map
            bulkData.put('orgWideEmailMap', orgWideEmailMap);
            bulkData.put('producerUserMap', producerUserMap);
            bulkData.put('accountManagerUserMap', accountManagerUserMap);
            bulkData.put('accountContactsMap', accountContactsMap);
        }

        return bulkData;
    }

    /**
     * @description Collects IDs from scope based on target object
     * @param scope The list of target records
     * @param automation The automation configuration
     * @return BulkDataIds The collected IDs
     */
    private static BulkDataIds collectIdsFromScope(List<sObject> scope, Communication_Automation__c automation) {
        Set<Id> producerIds = new Set<Id>();
        Set<Id> accountManagerIds = new Set<Id>();
        Set<Id> accountIds = new Set<Id>();

        for (sObject targetRecord : scope) {
            switch on automation.Target_Object__c {
                when 'VRNA__Policy__c' {
                    collectPolicyIds(targetRecord, producerIds, accountManagerIds, accountIds);
                }
                when 'Account' {
                    collectAccountIds(targetRecord, producerIds, accountManagerIds, accountIds);
                }
            }
        }

        return new BulkDataIds(producerIds, accountManagerIds, accountIds);
    }

    /**
     * @description Collects IDs from policy record
     * @param targetRecord The policy record
     * @param producerIds Set to collect producer IDs
     * @param accountManagerIds Set to collect account manager IDs
     * @param accountIds Set to collect account IDs
     */
    private static void collectPolicyIds(
        sObject targetRecord,
        Set<Id> producerIds,
        Set<Id> accountManagerIds,
        Set<Id> accountIds
    ) {
        if (targetRecord.get('VRNA__Primary_Producer__c') != null) {
            producerIds.add((Id) targetRecord.get('VRNA__Primary_Producer__c'));
        }
        if (targetRecord.get('VRNA__Account_Manager__c') != null) {
            accountManagerIds.add((Id) targetRecord.get('VRNA__Account_Manager__c'));
        }
        if (targetRecord.get('VRNA__Account__c') != null) {
            accountIds.add((Id) targetRecord.get('VRNA__Account__c'));
        }
    }

    /**
     * @description Collects IDs from account record
     * @param targetRecord The account record
     * @param producerIds Set to collect producer IDs
     * @param accountManagerIds Set to collect account manager IDs
     * @param accountIds Set to collect account IDs
     */
    private static void collectAccountIds(
        sObject targetRecord,
        Set<Id> producerIds,
        Set<Id> accountManagerIds,
        Set<Id> accountIds
    ) {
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

    /**
     * @description Builds org-wide email map
     * @return Map<String, Id> Map of email addresses to org-wide email IDs
     */
    private static Map<String, Id> buildOrgWideEmailMap() {
        Map<String, Id> orgWideEmailMap = new Map<String, Id>();

        if (!Schema.sObjectType.OrgWideEmailAddress.isAccessible()) {
            return orgWideEmailMap;
        }

        List<OrgWideEmailAddress> orgWideEmails = [
            SELECT Id, Address
            FROM OrgWideEmailAddress
            WHERE Address = 'donotreply@renegadeinsurance.com' AND IsVerified = TRUE
        ];

        if (!orgWideEmails.isEmpty()) {
            orgWideEmailMap.put('donotreply@renegadeinsurance.com', orgWideEmails[0].Id);
        }
        return orgWideEmailMap;
    }

    /**
     * @description Builds producer user map
     * @param producerIds Set of producer user IDs
     * @return Map<Id, User> Map of producer user IDs to User records
     */
    private static Map<Id, User> buildProducerUserMap(Set<Id> producerIds) {
        if (producerIds.isEmpty() || !Schema.sObjectType.User.isAccessible()) {
            return new Map<Id, User>();
        }

        return new Map<Id, User>(
            [
                SELECT Id, Email
                FROM User
                WHERE Id IN :producerIds AND Email != NULL
            ]
        );
    }

    /**
     * @description Builds account manager user map
     * @param accountManagerIds Set of account manager user IDs
     * @return Map<Id, User> Map of account manager user IDs to User records
     */
    private static Map<Id, User> buildAccountManagerUserMap(Set<Id> accountManagerIds) {
        if (accountManagerIds.isEmpty() || !Schema.sObjectType.User.isAccessible()) {
            return new Map<Id, User>();
        }

        return new Map<Id, User>(
            [
                SELECT Id, Email
                FROM User
                WHERE Id IN :accountManagerIds AND Email != NULL
            ]
        );
    }

    /**
     * @description Builds account contacts map
     * @param accountIds Set of account IDs
     * @return Map<Id, List<Contact>> Map of account IDs to their contacts
     */
    private static Map<Id, List<Contact>> buildAccountContactsMap(Set<Id> accountIds) {
        Map<Id, List<Contact>> accountContactsMap = new Map<Id, List<Contact>>();

        if (accountIds.isEmpty() || !Schema.sObjectType.Contact.isAccessible()) {
            return accountContactsMap;
        }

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

        return accountContactsMap;
    }

    /**
     * @description Inner class to hold bulk data IDs
     * @author Binod Mishra
     */
    private class BulkDataIds {
        /** @description Set of producer IDs */
        public Set<Id> producerIds;
        /** @description Set of account manager IDs */
        public Set<Id> accountManagerIds;
        /** @description Set of account IDs */
        public Set<Id> accountIds;

        /**
         * @description Constructor for BulkDataIds
         * @param producerIds Set of producer IDs
         * @param accountManagerIds Set of account manager IDs
         * @param accountIds Set of account IDs
         */
        public BulkDataIds(Set<Id> producerIds, Set<Id> accountManagerIds, Set<Id> accountIds) {
            this.producerIds = producerIds;
            this.accountManagerIds = accountManagerIds;
            this.accountIds = accountIds;
        }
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
}
