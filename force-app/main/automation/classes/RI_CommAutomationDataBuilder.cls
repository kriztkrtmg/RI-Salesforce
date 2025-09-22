/**
 * @description Helper class for building and collecting automation data
 *              Contains methods for data collection, ID gathering, and map building
 * @author Binod Mishra
 */
@SuppressWarnings('PMD.ExcessiveParameterList')
public with sharing class RI_CommAutomationDataBuilder {
    /**
     * @description Collects IDs from scope based on target object
     * @param scope The list of target records
     * @param automation The automation configuration
     * @return BulkDataIds The collected IDs
     */
    public static BulkDataIds collectIdsFromScope(List<sObject> scope, Communication_Automation__c automation) {
        Set<Id> producerIds = new Set<Id>();
        Set<Id> accountManagerIds = new Set<Id>();
        Set<Id> accountIds = new Set<Id>();
        Set<Id> csrIds = new Set<Id>();
        Set<Id> emailTemplateIds = new Set<Id>();

        // Collect email template IDs from automation
        Logger.info('Collecting email template IDs from automation');
        if (automation.Email_Automations__r != null) {
            Logger.info('Found ' + automation.Email_Automations__r.size() + ' email automations');
            for (Email_Automation__c emailAuto : automation.Email_Automations__r) {
                if (emailAuto.Email_Template__c != null) {
                    emailTemplateIds.add(emailAuto.Email_Template__c);
                    Logger.info('Added email template ID: ' + emailAuto.Email_Template__c);
                } else {
                    Logger.warn('Email automation has null template ID');
                }
            }
        } else {
            Logger.info('No email automations found in automation');
        }

        Logger.info('Total email template IDs collected: ' + emailTemplateIds.size() + ' - ' + emailTemplateIds);

        for (sObject targetRecord : scope) {
            switch on automation.Target_Object__c {
                when 'VRNA__Policy__c' {
                    collectPolicyIds(targetRecord, producerIds, accountManagerIds, accountIds, csrIds);
                }
                when 'Account' {
                    collectAccountIds(targetRecord, producerIds, accountManagerIds, accountIds, csrIds);
                }
            }
        }

        return new BulkDataIds(producerIds, accountManagerIds, accountIds, csrIds, emailTemplateIds);
    }

    /**
     * @description Collects IDs from policy record
     * @param targetRecord The policy record
     * @param producerIds Set to collect producer IDs
     * @param accountManagerIds Set to collect account manager IDs
     * @param accountIds Set to collect account IDs
     * @param csrIds Set to collect CSR IDs
     */
    public static void collectPolicyIds(
        sObject targetRecord,
        Set<Id> producerIds,
        Set<Id> accountManagerIds,
        Set<Id> accountIds,
        Set<Id> csrIds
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
        if (targetRecord.get('Customer_Service_Representative__c') != null) {
            csrIds.add((Id) targetRecord.get('Customer_Service_Representative__c'));
        }
    }

    /**
     * @description Collects IDs from account record
     * @param targetRecord The account record
     * @param producerIds Set to collect producer IDs
     * @param accountManagerIds Set to collect account manager IDs
     * @param accountIds Set to collect account IDs
     * @param csrIds Set to collect CSR IDs
     */
    public static void collectAccountIds(
        sObject targetRecord,
        Set<Id> producerIds,
        Set<Id> accountManagerIds,
        Set<Id> accountIds,
        Set<Id> csrIds
    ) {
        if (targetRecord.getSObjects('VRNA__Policies__r') != null) {
            for (sObject policy : targetRecord.getSObjects('VRNA__Policies__r')) {
                if (policy.get('VRNA__Primary_Producer__c') != null) {
                    producerIds.add((Id) policy.get('VRNA__Primary_Producer__c'));
                }
                if (policy.get('VRNA__Account_Manager__c') != null) {
                    accountManagerIds.add((Id) policy.get('VRNA__Account_Manager__c'));
                }
                if (policy.get('Customer_Service_Representative__c') != null) {
                    csrIds.add((Id) policy.get('Customer_Service_Representative__c'));
                }
            }
        }
        accountIds.add(targetRecord.Id);
    }

    /**
     * @description Builds org-wide email map
     * @return Map<String, Id> Map of email addresses to org-wide email IDs
     */
    public static Map<String, Id> buildOrgWideEmailMap() {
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
    public static Map<Id, User> buildProducerUserMap(Set<Id> producerIds) {
        if (producerIds.isEmpty() || !Schema.sObjectType.User.isAccessible()) {
            return new Map<Id, User>();
        }

        String fieldList = buildDynamicFieldList('User');
        String query =
            'SELECT ' +
            String.escapeSingleQuotes(fieldList) +
            ' FROM User WHERE Id IN :producerIds AND Email != NULL';

        Logger.info('buildProducerUserMap: Executing query: ' + query);

        List<User> users = Database.query(query);
        return new Map<Id, User>(users);
    }

    /**
     * @description Builds account manager user map
     * @param accountManagerIds Set of account manager user IDs
     * @return Map<Id, User> Map of account manager user IDs to User records
     */
    public static Map<Id, User> buildAccountManagerUserMap(Set<Id> accountManagerIds) {
        if (accountManagerIds.isEmpty() || !Schema.sObjectType.User.isAccessible()) {
            return new Map<Id, User>();
        }

        String fieldList = buildDynamicFieldList('User');
        String query =
            'SELECT ' +
            String.escapeSingleQuotes(fieldList) +
            ' FROM User WHERE Id IN :accountManagerIds AND Email != NULL';

        Logger.info('buildAccountManagerUserMap: Executing query: ' + query);

        List<User> users = Database.query(query);
        return new Map<Id, User>(users);
    }

    /**
     * @description Builds CSR user map
     * @param csrIds Set of CSR user IDs
     * @return Map<Id, User> Map of CSR user IDs to User records
     */
    public static Map<Id, User> buildCSRUserMap(Set<Id> csrIds) {
        if (csrIds.isEmpty() || !Schema.sObjectType.User.isAccessible()) {
            return new Map<Id, User>();
        }

        String fieldList = buildDynamicFieldList('User');
        String query =
            'SELECT ' +
            String.escapeSingleQuotes(fieldList) +
            ' FROM User WHERE Id IN :csrIds AND Email != NULL';

        Logger.info('buildCSRUserMap: Executing query: ' + query);

        List<User> users = Database.query(query);
        return new Map<Id, User>(users);
    }

    /**
     * @description Builds account contacts map
     * @param accountIds Set of account IDs
     * @return Map<Id, List<Contact>> Map of account IDs to their contacts
     */
    public static Map<Id, List<Contact>> buildAccountContactsMap(Set<Id> accountIds) {
        Map<Id, List<Contact>> accountContactsMap = new Map<Id, List<Contact>>();

        if (accountIds.isEmpty() || !Schema.sObjectType.Contact.isAccessible()) {
            return accountContactsMap;
        }

        String fieldList = buildDynamicFieldList('Contact');
        String query =
            'SELECT ' +
            String.escapeSingleQuotes(fieldList) +
            ' FROM Contact WHERE AccountId IN :accountIds AND Email != NULL ORDER BY AccountId, CreatedDate ASC';

        Logger.info('buildAccountContactsMap: Executing query: ' + query);

        List<Contact> allContacts = Database.query(query);

        for (Contact contact : allContacts) {
            if (!accountContactsMap.containsKey(contact.AccountId)) {
                accountContactsMap.put(contact.AccountId, new List<Contact>());
            }
            accountContactsMap.get(contact.AccountId).add(contact);
        }

        return accountContactsMap;
    }

    /**
     * @description Builds email template map
     * @param emailTemplateIds Set of email template IDs
     * @return Map<Id, EmailTemplate> Map of email template IDs to EmailTemplate records
     */
    public static Map<Id, EmailTemplate> buildEmailTemplateMap(Set<Id> emailTemplateIds) {
        Map<Id, EmailTemplate> emailTemplateMap = new Map<Id, EmailTemplate>();

        Logger.info(
            'Building email template map for ' + emailTemplateIds.size() + ' template IDs: ' + emailTemplateIds
        );

        if (emailTemplateIds.isEmpty() || !Schema.sObjectType.EmailTemplate.isAccessible()) {
            Logger.info('Email template IDs is empty or not accessible, returning empty map');
            return emailTemplateMap;
        }

        List<EmailTemplate> emailTemplates = [
            SELECT Id, Subject, HtmlValue, Body, Name, Markup, TemplateType
            FROM EmailTemplate
            WHERE Id IN :emailTemplateIds
            WITH SECURITY_ENFORCED
        ];

        Logger.info('Retrieved ' + emailTemplates.size() + ' email templates from database');
        for (EmailTemplate template : emailTemplates) {
            Logger.info(
                'Template: ' + template.Name + ' (ID: ' + template.Id + ', Type: ' + template.TemplateType + ')'
            );
        }

        emailTemplateMap = new Map<Id, EmailTemplate>(emailTemplates);
        Logger.info('Created email template map with ' + emailTemplateMap.size() + ' templates');

        return emailTemplateMap;
    }

    /**
     * @description Builds recipient records map for email automations
     * @param scope The list of target records
     * @param automation The automation configuration
     * @param accountContactsMap Map of account IDs to their contacts
     * @return Map<String, Object> Map containing recipientContact and recipientUser records
     */
    public static Map<String, Object> buildRecipientRecordsMap(
        List<sObject> scope,
        Communication_Automation__c automation,
        Map<Id, List<Contact>> accountContactsMap
    ) {
        Map<String, Object> recipientRecordsMap = new Map<String, Object>();

        Logger.info('Building recipient records map for ' + scope.size() + ' records');

        if (automation.Email_Automations__r == null || automation.Email_Automations__r.isEmpty()) {
            Logger.info('No email automations found, skipping recipient records collection');
            return recipientRecordsMap;
        }

        Set<Id> contactIds = new Set<Id>();
        Set<Id> userIds = new Set<Id>();

        // Collect recipient IDs for all records in scope
        for (sObject targetRecord : scope) {
            Id recipientId = RI_CommAutomationEmailHelperUtils.getEmailRecipient(
                targetRecord,
                automation.Email_Automations__r[0],
                automation,
                accountContactsMap
            );

            if (recipientId != null) {
                if (recipientId.getSObjectType() == Contact.sObjectType) {
                    contactIds.add(recipientId);
                } else if (recipientId.getSObjectType() == User.sObjectType) {
                    userIds.add(recipientId);
                }
            }
        }

        // Query and add Contact records
        if (!contactIds.isEmpty()) {
            String contactFieldList = buildDynamicFieldList('Contact');
            String contactQuery =
                'SELECT ' +
                String.escapeSingleQuotes(contactFieldList) +
                ' FROM Contact WHERE Id IN :contactIds WITH SECURITY_ENFORCED';

            Logger.info('buildRecipientRecordsMap: Executing contact query: ' + contactQuery);

            List<Contact> contacts = Database.query(contactQuery);

            if (!contacts.isEmpty()) {
                recipientRecordsMap.put('recipientContact', contacts[0]); // Use first contact for now
                Logger.info('Added recipient contact: ' + contacts[0].Id);
            }
        }

        // Query and add User records
        if (!userIds.isEmpty()) {
            String userFieldList = buildDynamicFieldList('User');
            String userQuery =
                'SELECT ' +
                String.escapeSingleQuotes(userFieldList) +
                ' FROM User WHERE Id IN :userIds WITH SECURITY_ENFORCED';

            Logger.info('buildRecipientRecordsMap: Executing user query: ' + userQuery);

            // Field list is dynamically built from schema and properly escaped
            @SuppressWarnings('PMD.ApexSOQLInjection')
            List<User> users = Database.query(userQuery);

            if (!users.isEmpty()) {
                recipientRecordsMap.put('recipientUser', users[0]); // Use first user for now
                Logger.info('Added recipient user: ' + users[0].Id);
            }
        }

        Logger.info('Recipient records map keys: ' + recipientRecordsMap.keySet());
        return recipientRecordsMap;
    }

    /**
     * @description Dynamically builds a comma-separated list of all accessible fields for an object
     * @param objectName The API name of the object (e.g., 'User', 'Contact', 'VRNA__Policy__c')
     * @return String Comma-separated list of field names
     */
    public static String buildDynamicFieldList(String objectName) {
        Set<String> normalizedFieldNames = new Set<String>(); // Use Set to avoid duplicates
        Map<String, String> normalizedToOriginal = new Map<String, String>(); // Map normalized to original field names

        try {
            // Get SObject type and describe fields
            Schema.SObjectType objectType = Schema.getGlobalDescribe().get(objectName);
            if (objectType == null) {
                Logger.warn('buildDynamicFieldList: Unknown object: ' + objectName);
                return 'Id';
            }

            Map<String, Schema.SObjectField> fieldMap = objectType.getDescribe().fields.getMap();

            for (String fieldName : fieldMap.keySet()) {
                Schema.SObjectField field = fieldMap.get(fieldName);
                Schema.DescribeFieldResult fieldDescribe = field.getDescribe();

                // Skip non-accessible fields
                if (!fieldDescribe.isAccessible()) {
                    continue;
                }

                // Normalize field name to lowercase to prevent case-sensitive duplicates
                String normalizedFieldName = fieldName.toLowerCase();

                // Skip system fields that might cause issues in queries
                if (!fieldDescribe.isCustom()) {
                    // Only include common system fields that are safe to query
                    if (
                        fieldName == 'Id' ||
                        fieldName == 'Name' ||
                        fieldName == 'CreatedDate' ||
                        fieldName == 'LastModifiedDate' ||
                        fieldName == 'LastActivityDate' ||
                        fieldName == 'OwnerId' ||
                        fieldName == 'IsDeleted' ||
                        fieldName == 'AccountId' ||
                        fieldName == 'Email' ||
                        fieldName == 'Phone' ||
                        fieldName == 'FirstName' ||
                        fieldName == 'LastName' ||
                        fieldName == 'Title' ||
                        fieldName == 'Department'
                    ) {
                        // Only add if we haven't seen this normalized field name before
                        if (!normalizedFieldNames.contains(normalizedFieldName)) {
                            normalizedFieldNames.add(normalizedFieldName);
                            normalizedToOriginal.put(normalizedFieldName, fieldName);
                        }
                    }
                } else {
                    // Include all custom fields
                    if (!normalizedFieldNames.contains(normalizedFieldName)) {
                        normalizedFieldNames.add(normalizedFieldName);
                        normalizedToOriginal.put(normalizedFieldName, fieldName);
                    }
                }
            }
        } catch (Exception e) {
            Logger.warn('buildDynamicFieldList: Error getting fields for ' + objectName + ': ' + e.getMessage());
            return 'Id';
        }

        // Always ensure Id is included (case-insensitive)
        if (!normalizedFieldNames.contains('id')) {
            normalizedFieldNames.add('id');
            normalizedToOriginal.put('id', 'Id');
        }

        // Convert Set to List and sort to ensure consistent ordering
        List<String> sortedNormalizedNames = new List<String>(normalizedFieldNames);
        sortedNormalizedNames.sort();

        // Ensure Id is always first
        if (sortedNormalizedNames.contains('id')) {
            sortedNormalizedNames.remove(sortedNormalizedNames.indexOf('id'));
            sortedNormalizedNames.add(0, 'id');
        }

        // Convert back to original field names
        List<String> finalFieldNames = new List<String>();
        for (String normalizedName : sortedNormalizedNames) {
            finalFieldNames.add(normalizedToOriginal.get(normalizedName));
        }

        String fieldList = String.join(finalFieldNames, ', ');
        Logger.info(
            'buildDynamicFieldList: Built field list for ' + objectName + ' with ' + finalFieldNames.size() + ' fields'
        );

        return fieldList;
    }

    /**
     * @description Inner class to hold bulk data IDs
     * @author Binod Mishra
     */
    public class BulkDataIds {
        /** @description Set of producer IDs */
        public Set<Id> producerIds;
        /** @description Set of account manager IDs */
        public Set<Id> accountManagerIds;
        /** @description Set of account IDs */
        public Set<Id> accountIds;
        /** @description Set of CSR IDs */
        public Set<Id> csrIds;
        /** @description Set of email template IDs */
        public Set<Id> emailTemplateIds;

        /**
         * @description Constructor for BulkDataIds
         * @param producerIds Set of producer IDs
         * @param accountManagerIds Set of account manager IDs
         * @param accountIds Set of account IDs
         * @param csrIds Set of CSR IDs
         * @param emailTemplateIds Set of email template IDs
         */
        public BulkDataIds(
            Set<Id> producerIds,
            Set<Id> accountManagerIds,
            Set<Id> accountIds,
            Set<Id> csrIds,
            Set<Id> emailTemplateIds
        ) {
            this.producerIds = producerIds;
            this.accountManagerIds = accountManagerIds;
            this.accountIds = accountIds;
            this.csrIds = csrIds;
            this.emailTemplateIds = emailTemplateIds;
        }
    }
}
