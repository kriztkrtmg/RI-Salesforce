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
        if (automation.Email_Automations__r != null) {
            for (Email_Automation__c emailAuto : automation.Email_Automations__r) {
                if (emailAuto.Email_Template__c != null) {
                    emailTemplateIds.add(emailAuto.Email_Template__c);
                }
            }
        }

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
    public static Map<Id, User> buildAccountManagerUserMap(Set<Id> accountManagerIds) {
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
     * @description Builds CSR user map
     * @param csrIds Set of CSR user IDs
     * @return Map<Id, User> Map of CSR user IDs to User records
     */
    public static Map<Id, User> buildCSRUserMap(Set<Id> csrIds) {
        if (csrIds.isEmpty() || !Schema.sObjectType.User.isAccessible()) {
            return new Map<Id, User>();
        }

        return new Map<Id, User>(
            [
                SELECT Id, Email
                FROM User
                WHERE Id IN :csrIds AND Email != NULL
            ]
        );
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
     * @description Builds email template map
     * @param emailTemplateIds Set of email template IDs
     * @return Map<Id, EmailTemplate> Map of email template IDs to EmailTemplate records
     */
    public static Map<Id, EmailTemplate> buildEmailTemplateMap(Set<Id> emailTemplateIds) {
        Map<Id, EmailTemplate> emailTemplateMap = new Map<Id, EmailTemplate>();

        if (emailTemplateIds.isEmpty() || !Schema.sObjectType.EmailTemplate.isAccessible()) {
            return emailTemplateMap;
        }

        List<EmailTemplate> emailTemplates = [
            SELECT Id, Subject, HtmlValue, Body, Name, Markup, TemplateType
            FROM EmailTemplate
            WHERE Id IN :emailTemplateIds
            WITH SECURITY_ENFORCED
        ];

        return new Map<Id, EmailTemplate>(emailTemplates);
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
