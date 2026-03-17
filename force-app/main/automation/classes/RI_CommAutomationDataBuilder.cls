/**
 * @description Helper class for building and collecting automation data
 *              Contains methods for data collection, ID gathering, and map building
 * @author Binod Mishra
 * @date 2025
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
        Set<Id> smsTemplateIds = new Set<Id>();

        // Collect email template IDs from automation
        Logger.info('Collecting email template IDs from automation');
        if (
            automation.Email_Automations__r != null &&
            !automation.Email_Automations__r.isEmpty() &&
            automation.Email_Automations__r[0].Email_Template__c != null
        ) {
            Logger.info('Found ' + automation.Email_Automations__r.size() + ' email automations');
            emailTemplateIds.add(automation.Email_Automations__r[0].Email_Template__c);
            Logger.info('Added email template ID: ' + automation.Email_Automations__r[0].Email_Template__c);
        } else {
            Logger.info('No email automations found in automation');
        }

        Logger.info('Total email template IDs collected: ' + emailTemplateIds.size() + ' - ' + emailTemplateIds);

        // Collect SMS template IDs from automation
        Logger.info('Collecting SMS template IDs from automation');
        if (
            automation.SMS_Automations__r != null &&
            !automation.SMS_Automations__r.isEmpty() &&
            automation.SMS_Automations__r[0].SMS_Template__c != null
        ) {
            Logger.info('Found ' + automation.SMS_Automations__r.size() + ' SMS automations');
            smsTemplateIds.add(automation.SMS_Automations__r[0].SMS_Template__c);
            Logger.info('Added SMS template ID: ' + automation.SMS_Automations__r[0].SMS_Template__c);
        } else {
            Logger.info('No SMS automations found in automation');
        }

        Logger.info('Total SMS template IDs collected: ' + smsTemplateIds.size() + ' - ' + smsTemplateIds);

        for (sObject targetRecord : scope) {
            switch on automation.Target_Object__c {
                when 'VRNA__Policy__c' {
                    collectPolicyIds(targetRecord, producerIds, accountManagerIds, accountIds, csrIds);
                }
                when 'VRNA__Change_Request_Endorsement__c' {
                    // Policy Change: scope is already resolved to policies
                    collectPolicyIds(targetRecord, producerIds, accountManagerIds, accountIds, csrIds);
                }
                when 'Account' {
                    collectAccountIds(targetRecord, producerIds, accountManagerIds, accountIds, csrIds);
                }
            }
        }

        return new BulkDataIds(producerIds, accountManagerIds, accountIds, csrIds, emailTemplateIds, smsTemplateIds);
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
        // For Account records, collect IDs directly from Account fields
        if (targetRecord.get('VRNA__Primary_Producer__c') != null) {
            producerIds.add((Id) targetRecord.get('VRNA__Primary_Producer__c'));
        }
        if (targetRecord.get('VRNA__Account_Manager__c') != null) {
            accountManagerIds.add((Id) targetRecord.get('VRNA__Account_Manager__c'));
        }
        // Note: Account records don't have CSR field

        accountIds.add(targetRecord.Id);
    }

    /**
     * @description Builds org-wide email map
     * @return Map<String, Id> Map of email addresses to org-wide email IDs
     */
    public static Map<String, Id> buildOrgWideEmailMap() {
        Map<String, Id> orgWideEmailMap = new Map<String, Id>();

        if (!Schema.sObjectType.OrgWideEmailAddress.isAccessible()) {
            Logger.warn('OrgWideEmailAddress is not accessible');
            return orgWideEmailMap;
        }

        // Query ALL verified org-wide email addresses (not just donotreply)
        // This allows sending from Producer, Account Manager, Owner emails if they have org-wide addresses
        List<OrgWideEmailAddress> orgWideEmails = [
            SELECT Id, Address
            FROM OrgWideEmailAddress
            WHERE IsVerified = TRUE
        ];

        Logger.info('Found ' + orgWideEmails.size() + ' verified org-wide email addresses');

        for (OrgWideEmailAddress orgWideEmail : orgWideEmails) {
            orgWideEmailMap.put(orgWideEmail.Address, orgWideEmail.Id);
            Logger.info('Org-Wide Email: ' + orgWideEmail.Address + ' -> ' + orgWideEmail.Id);
        }

        return orgWideEmailMap;
    }

    /**
     * @description Container for account contact-related maps
     * @author Binod Mishra
     * @date 2025
     */
    public class AccountContactsData {
        /** @description Map of account IDs to their contacts */
        public Map<Id, List<Contact>> accountContactsMap;
        /** @description Flat map of Contact IDs to Contact records */
        public Map<Id, Contact> contactByIdMap;

        /**
         * @description Constructor for AccountContactsData
         * @param accountContactsMap Map of account IDs to their contacts
         * @param contactByIdMap Flat map of Contact IDs to Contact records
         */
        @SuppressWarnings('PMD.ExcessiveParameterList')
        public AccountContactsData(Map<Id, List<Contact>> accountContactsMap, Map<Id, Contact> contactByIdMap) {
            this.accountContactsMap = accountContactsMap;
            this.contactByIdMap = contactByIdMap;
        }
    }

    /**
     * @description Builds account contacts data (both per-account and per-contact maps)
     * @param accountIds Set of account IDs
     * @return AccountContactsData Wrapper containing both maps
     */
    @SuppressWarnings('PMD.ApexSOQLInjection')
    public static AccountContactsData buildAccountContactsData(Set<Id> accountIds) {
        Map<Id, List<Contact>> accountContactsMap = new Map<Id, List<Contact>>();
        Map<Id, Contact> contactByIdMap = new Map<Id, Contact>();

        if (accountIds.isEmpty() || !Schema.sObjectType.Contact.isAccessible()) {
            return new AccountContactsData(accountContactsMap, contactByIdMap);
        }

        String fieldList = buildDynamicFieldList('Contact');
        // Ensure AccountId is always included for the query logic
        if (!fieldList.contains('AccountId')) {
            fieldList += ', AccountId';
        }
        String query =
            'SELECT ' +
            fieldList +
            ' FROM Contact WHERE AccountId IN :accountIds ORDER BY AccountId, CreatedDate DESC';

        Logger.info('buildAccountContactsMap: Executing query: ' + query);

        List<Contact> allContacts = Database.query(query);

        for (Contact contact : allContacts) {
            if (!accountContactsMap.containsKey(contact.AccountId)) {
                accountContactsMap.put(contact.AccountId, new List<Contact>());
            }
            accountContactsMap.get(contact.AccountId).add(contact);

            // Populate flat map at the same time to avoid an extra loop elsewhere
            contactByIdMap.put(contact.Id, contact);
        }

        return new AccountContactsData(accountContactsMap, contactByIdMap);
    }

    /**
     * @description Builds account contacts map (legacy API)
     * @param accountIds Set of account IDs
     * @return Map<Id, List<Contact>> Map of account IDs to their contacts
     */
    public static Map<Id, List<Contact>> buildAccountContactsMap(Set<Id> accountIds) {
        return buildAccountContactsData(accountIds).accountContactsMap;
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

        emailTemplateMap = new Map<Id, EmailTemplate>(emailTemplates);
        Logger.info('Created email template map with ' + emailTemplateMap.size() + ' templates');

        return emailTemplateMap;
    }

    /**
     * @description Builds SMS template map from collected IDs
     * @param smsTemplateIds Set of SMS template IDs
     * @return Map<Id, SMS_Template__c> Map of SMS templates by ID
     */
    public static Map<Id, SMS_Template__c> buildSMSTemplateMap(Set<Id> smsTemplateIds) {
        Map<Id, SMS_Template__c> smsTemplateMap = new Map<Id, SMS_Template__c>();

        if (smsTemplateIds == null || smsTemplateIds.isEmpty()) {
            Logger.info('No SMS template IDs to query');
            return smsTemplateMap;
        }

        if (!Schema.sObjectType.SMS_Template__c.isAccessible()) {
            Logger.error('User does not have access to SMS_Template__c');
            return smsTemplateMap;
        }

        Logger.info('Querying ' + smsTemplateIds.size() + ' SMS templates');

        try {
            smsTemplateMap = new Map<Id, SMS_Template__c>(
                [
                    SELECT Id, Name, Body__c, IsActive__c, Category__c
                    FROM SMS_Template__c
                    WHERE Id IN :smsTemplateIds
                    WITH USER_MODE
                ]
            );

            Logger.info('Created SMS template map with ' + smsTemplateMap.size() + ' templates');
        } catch (Exception e) {
            Logger.error('Error querying SMS templates: ' + e.getMessage());
        }

        return smsTemplateMap;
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
        return RI_CommAutomationRecipientBuilder.buildRecipientRecordsMap(scope, automation, accountContactsMap);
    }

    /**
     * @description Dynamically builds a comma-separated list of all accessible fields for an object
     * @param objectName The API name of the object (e.g., 'User', 'Contact', 'VRNA__Policy__c')
     * @return String Comma-separated list of field names
     */
    public static String buildDynamicFieldList(String objectName) {
        return RI_CommAutomationFieldBuilder.buildDynamicFieldList(objectName);
    }

    /**
     * @description Inner class to hold bulk data IDs
     * @author Binod Mishra
     * @date 2025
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
        /** @description Set of SMS template IDs */
        public Set<Id> smsTemplateIds;

        /**
         * @description Constructor for BulkDataIds
         * @param producerIds Set of producer IDs
         * @param accountManagerIds Set of account manager IDs
         * @param accountIds Set of account IDs
         * @param csrIds Set of CSR IDs
         * @param emailTemplateIds Set of email template IDs
         * @param smsTemplateIds Set of SMS template IDs
         */
        @SuppressWarnings('PMD.ExcessiveParameterList')
        public BulkDataIds(
            Set<Id> producerIds,
            Set<Id> accountManagerIds,
            Set<Id> accountIds,
            Set<Id> csrIds,
            Set<Id> emailTemplateIds,
            Set<Id> smsTemplateIds
        ) {
            this.producerIds = producerIds;
            this.accountManagerIds = accountManagerIds;
            this.accountIds = accountIds;
            this.csrIds = csrIds;
            this.emailTemplateIds = emailTemplateIds;
            this.smsTemplateIds = smsTemplateIds;
        }
    }
}
