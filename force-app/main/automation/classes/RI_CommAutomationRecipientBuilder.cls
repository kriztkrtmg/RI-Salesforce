/**
 * @description Helper class for building recipient records for email automation
 *              Handles recipient data collection and querying
 * @author Binod Mishra
 * @date 2025
 */
public with sharing class RI_CommAutomationRecipientBuilder {
    /**
     * @description Builds a map of recipient records (Contact and User) for email automation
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
        collectRecipientIds(scope, automation, accountContactsMap, contactIds, userIds);

        // Query and add Contact records
        if (!contactIds.isEmpty()) {
            addContactRecords(contactIds, recipientRecordsMap);
        }

        // Query and add User records
        if (!userIds.isEmpty()) {
            addUserRecords(userIds, recipientRecordsMap);
        }

        Logger.info('Recipient records map keys: ' + recipientRecordsMap.keySet());
        return recipientRecordsMap;
    }

    /**
     * @description Collects recipient IDs from scope records
     * @param scope The list of target records
     * @param automation The automation configuration
     * @param accountContactsMap Map of account IDs to their contacts
     * @param contactIds Set to collect contact IDs
     * @param userIds Set to collect user IDs
     */
    @SuppressWarnings('PMD.ExcessiveParameterList')
    private static void collectRecipientIds(
        List<sObject> scope,
        Communication_Automation__c automation,
        Map<Id, List<Contact>> accountContactsMap,
        Set<Id> contactIds,
        Set<Id> userIds
    ) {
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
    }

    /**
     * @description Adds contact records to the recipient map
     * @param contactIds Set of contact IDs
     * @param recipientRecordsMap Map to add contact records to
     */
    private static void addContactRecords(Set<Id> contactIds, Map<String, Object> recipientRecordsMap) {
        String contactFieldList = RI_CommAutomationFieldBuilder.buildDynamicFieldList('Contact');
        String contactQuery = buildContactQuery(contactFieldList, contactIds);

        Logger.info('buildRecipientRecordsMap: Executing contact query: ' + contactQuery);

        List<Contact> contacts = Database.query(contactQuery);

        if (!contacts.isEmpty()) {
            recipientRecordsMap.put('recipientContact', contacts[0]); // Use first contact for now
            Logger.info('Added recipient contact: ' + contacts[0].Id);
        }
    }

    /**
     * @description Adds user records to the recipient map
     * @param userIds Set of user IDs
     * @param recipientRecordsMap Map to add user records to
     */
    private static void addUserRecords(Set<Id> userIds, Map<String, Object> recipientRecordsMap) {
        String userFieldList = RI_CommAutomationFieldBuilder.buildDynamicFieldList('User');
        String userQuery = buildUserQuery(userFieldList, userIds);

        Logger.info('buildRecipientRecordsMap: Executing user query: ' + userQuery);

        // Field list is dynamically built from schema and properly escaped
        @SuppressWarnings('PMD.ApexSOQLInjection')
        List<User> users = Database.query(userQuery);

        if (!users.isEmpty()) {
            recipientRecordsMap.put('recipientUser', users[0]); // Use first user for now
            Logger.info('Added recipient user: ' + users[0].Id);
        }
    }

    /**
     * @description Builds contact query string
     * @param fieldList The field list for the query
     * @param contactIds Set of contact IDs
     * @return String The SOQL query string
     */
    private static String buildContactQuery(String fieldList, Set<Id> contactIds) {
        return 'SELECT ' +
            String.escapeSingleQuotes(fieldList) +
            ' FROM Contact WHERE Id IN :contactIds WITH SECURITY_ENFORCED';
    }

    /**
     * @description Builds user query string
     * @param fieldList The field list for the query
     * @param userIds Set of user IDs
     * @return String The SOQL query string
     */
    private static String buildUserQuery(String fieldList, Set<Id> userIds) {
        return 'SELECT ' +
            String.escapeSingleQuotes(fieldList) +
            ' FROM User WHERE Id IN :userIds WITH SECURITY_ENFORCED';
    }
}
