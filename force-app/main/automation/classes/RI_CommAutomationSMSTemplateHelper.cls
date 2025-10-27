/**
 * @description Helper class for SMS template operations in Communication Automation
 * @author Renegade
 */
@SuppressWarnings('PMD.ApexSOQLInjection')
public with sharing class RI_CommAutomationSMSTemplateHelper {
    /**
     * @description Gets SMS templates filtered by lifecycle/folder
     * @param folder The folder/lifecycle stage to filter by (e.g., Prospective, Onboarding, etc.)
     * @return List<Map<String, String>> List of SMS templates with ID, Name, Body, and Folder
     */
    @AuraEnabled
    public static List<Map<String, String>> getSMSTemplates(String folder) {
        List<Map<String, String>> templateList = new List<Map<String, String>>();

        try {
            if (!Schema.sObjectType.SMS_Template__c.isAccessible()) {
                Logger.error('User does not have access to SMS_Template__c');
                return templateList;
            }

            // Check if Folder__c field exists
            Map<String, Schema.SObjectField> fieldMap = Schema.sObjectType.SMS_Template__c.fields.getMap();
            Boolean hasFolderField = fieldMap.containsKey('Folder__c');

            // Build dynamic query based on folder parameter and field existence
            String query =
                'SELECT Id, Name, Body__c, Category__c' +
                (hasFolderField ? ', Folder__c' : '') +
                ' FROM SMS_Template__c ' +
                ' WHERE IsActive__c = true ';

            if (String.isNotBlank(folder) && hasFolderField) {
                query += 'AND Folder__c = :folder ';
            }

            query += 'ORDER BY Name ASC LIMIT 1000';

            Logger.info('SMS Template Query: ' + query + ' with folder: ' + folder);

            List<SMS_Template__c> templates = Database.query(query);

            for (SMS_Template__c template : templates) {
                Map<String, String> templateData = new Map<String, String>();
                templateData.put('value', template.Id);
                templateData.put('label', template.Name);
                templateData.put('body', template.Body__c);
                if (hasFolderField) {
                    templateData.put('folder', String.valueOf(template.get('Folder__c')));
                }
                templateData.put('category', template.Category__c);
                templateList.add(templateData);
            }

            Logger.info('Retrieved ' + templateList.size() + ' SMS templates for folder: ' + folder);
        } catch (Exception e) {
            Logger.error('Error retrieving SMS templates: ' + e.getMessage());
        }

        return templateList;
    }

    /**
     * @description Gets all SMS templates without filter
     * @return List<Map<String, String>> List of all SMS templates
     */
    @AuraEnabled
    public static List<Map<String, String>> getAllSMSTemplates() {
        return getSMSTemplates(null);
    }

    /**
     * @description Gets SMS template by ID
     * @param templateId The ID of the SMS template
     * @return Map<String, String> SMS template data
     */
    @AuraEnabled
    public static Map<String, String> getSMSTemplateById(String templateId) {
        Map<String, String> templateData = new Map<String, String>();

        try {
            if (!Schema.sObjectType.SMS_Template__c.isAccessible()) {
                Logger.error('User does not have access to SMS_Template__c');
                return templateData;
            }

            if (String.isBlank(templateId)) {
                return templateData;
            }

            // Check if Folder__c field exists
            Map<String, Schema.SObjectField> fieldMap = Schema.sObjectType.SMS_Template__c.fields.getMap();
            Boolean hasFolderField = fieldMap.containsKey('Folder__c') || fieldMap.containsKey('folder__c');

            String query =
                'SELECT Id, Name, Body__c, Category__c' +
                (hasFolderField ? ', Folder__c' : '') +
                ' FROM SMS_Template__c WHERE Id = :templateId LIMIT 1';

            List<SMS_Template__c> templates = Database.query(query);

            if (!templates.isEmpty()) {
                SMS_Template__c template = templates[0];
                templateData.put('id', template.Id);
                templateData.put('name', template.Name);
                templateData.put('body', template.Body__c);
                if (hasFolderField) {
                    templateData.put('folder', String.valueOf(template.get('Folder__c')));
                }
                templateData.put('category', template.Category__c);
            }
        } catch (Exception e) {
            Logger.error('Error retrieving SMS template by ID: ' + e.getMessage());
        }

        return templateData;
    }

    /**
     * @description Gets SMS template preview with merge fields resolved
     *              Reuses existing RI_FieldMerger infrastructure from email templates
     * @param templateId The ID of the SMS template
     * @param recordId The ID of the record to use for merge field resolution
     * @return String The preview of the SMS with merge fields resolved
     */
    @AuraEnabled
    public static String getSMSTemplatePreview(String templateId, String recordId) {
        try {
            if (String.isBlank(templateId)) {
                return 'No template selected';
            }

            Map<String, String> templateData = getSMSTemplateById(templateId);
            String body = templateData.get('body');

            if (String.isBlank(body)) {
                return 'Template body not found';
            }

            // If record ID is provided, resolve merge fields using existing RI_FieldMerger
            if (String.isNotBlank(recordId)) {
                Id recordIdObj = (Id) recordId;
                String objectType = recordIdObj.getSObjectType().getDescribe().getName();

                // Reuse RI_FieldMerger similar to email template preview
                if (objectType == 'VRNA__Policy__c') {
                    VRNA__Policy__c policy = queryPolicyWithRelationships(recordIdObj);
                    Contact contact = queryPrimaryContact(policy.VRNA__Account__c);
                    Account account = policy.getSObject('VRNA__Account__r') != null
                        ? (Account) policy.getSObject('VRNA__Account__r')
                        : null;
                    body = RI_FieldMerger.mergeTemplate(body, contact, null, policy, account);
                } else if (objectType == 'Account') {
                    Account account = queryAccountWithFields(recordIdObj);
                    Contact contact = queryPrimaryContact(recordIdObj);
                    body = RI_FieldMerger.mergeTemplate(body, contact, null, null, account);
                }
            }

            return body;
        } catch (Exception e) {
            Logger.error('Error getting SMS template preview: ' + e.getMessage());
            return 'Error loading preview: ' + e.getMessage();
        }
    }

    /**
     * @description Queries Policy record with relationships
     * @param policyId The policy ID
     * @return VRNA__Policy__c policy record
     */
    @SuppressWarnings('PMD.ApexSOQLInjection')
    public static VRNA__Policy__c queryPolicyWithRelationships(Id policyId) {
        if (!Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
            return null;
        }

        // Get field list from the same source as merge fields
        Map<String, String> policyFields = RI_CommAutomationFieldDefinitions.getFieldsForObject('VRNA__Policy__c');
        Set<String> fieldNames = policyFields.keySet();

        // Build dynamic query with all fields from field definitions
        // Note: Field names come from schema metadata, not user input
        List<String> queryFields = new List<String>(fieldNames);
        String query =
            'SELECT ' +
            String.join(queryFields, ', ') +
            ' FROM VRNA__Policy__c WHERE Id = :policyId LIMIT 1';

        List<VRNA__Policy__c> policies = Database.query(query);
        return policies.isEmpty() ? null : policies[0];
    }

    /**
     * @description Queries Account record with fields
     * @param accountId The account ID
     * @return Account record
     */
    @SuppressWarnings('PMD.ApexSOQLInjection')
    public static Account queryAccountWithFields(Id accountId) {
        if (!Schema.sObjectType.Account.isAccessible()) {
            return null;
        }

        // Get field list from the same source as merge fields
        Map<String, String> accountFields = RI_CommAutomationFieldDefinitions.getFieldsForObject('Account');
        Set<String> fieldNames = accountFields.keySet();

        // Build dynamic query with all fields from field definitions
        // Note: Field names come from schema metadata, not user input
        List<String> queryFields = new List<String>(fieldNames);
        String query = 'SELECT ' + String.join(queryFields, ', ') + ' FROM Account WHERE Id = :accountId LIMIT 1';

        List<Account> accounts = Database.query(query);
        return accounts.isEmpty() ? null : accounts[0];
    }

    /**
     * @description Queries primary contact for account
     * @param accountId The account ID
     * @return Contact record or null
     */
    @SuppressWarnings('PMD.ApexSOQLInjection')
    public static Contact queryPrimaryContact(Id accountId) {
        if (!Schema.sObjectType.Contact.isAccessible()) {
            return null;
        }

        // Get field list from the same source as merge fields
        Map<String, String> contactFields = RI_CommAutomationFieldDefinitions.getFieldsForObject('Contact');
        Set<String> fieldNames = contactFields.keySet();

        // Build dynamic query with all fields from field definitions
        // Note: Field names come from schema metadata, not user input
        List<String> queryFields = new List<String>(fieldNames);
        String query =
            'SELECT ' +
            String.join(queryFields, ', ') +
            ' FROM Contact WHERE AccountId = :accountId AND Email != NULL ' +
            'ORDER BY CreatedDate ASC LIMIT 1';

        List<Contact> contacts = Database.query(query);
        return contacts.isEmpty() ? null : contacts[0];
    }
}
