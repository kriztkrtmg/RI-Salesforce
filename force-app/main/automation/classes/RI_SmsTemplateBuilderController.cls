/**
 * @description Controller for SMS Template Builder LWC
 *              Handles SMS template creation (reuses email template builder for merge fields)
 * @author Renegade
 */
public with sharing class RI_SmsTemplateBuilderController {
    /**
     * @description Creates a new SMS template
     * @param templateName Name of the template
     * @param templateDescription Description of the template
     * @param smsBody Body content of the SMS
     * @param folder Folder/Lifecycle stage for the template
     * @param category Category for the template
     * @return String ID of the created template
     */
    @AuraEnabled
    @SuppressWarnings('PMD.ExcessiveParameterList')
    public static String createSmsTemplate(
        String templateName,
        String templateDescription,
        String smsBody,
        String folder,
        String category
    ) {
        try {
            if (!Schema.sObjectType.SMS_Template__c.isCreateable()) {
                throw new AuraHandledException('You do not have permission to create SMS templates');
            }
            // Validate inputs
            validateInputs(templateName, smsBody);

            // Check permissions
            checkPermissions();

            // Check for duplicates
            checkDuplicateTemplate(templateName);

            // Create SMS template record - check if Folder__c field exists
            SMS_Template__c smsTemplate = new SMS_Template__c(
                Name = templateName.trim(),
                Body__c = smsBody.trim(),
                Category__c = String.isBlank(category) ? 'General' : category,
                IsActive__c = true
            );

            // Set Folder__c if it exists as a field
            if (Schema.sObjectType.SMS_Template__c.fields.getMap().containsKey('Folder__c')) {
                smsTemplate.put('Folder__c', String.isBlank(folder) ? 'General' : folder);
            }

            // Note: Description field is not available on SMS_Template__c object

            insert smsTemplate;

            Logger.info('SMS template created successfully with ID: ' + smsTemplate.Id);
            return smsTemplate.Id;
        } catch (Exception e) {
            Logger.error('Failed to create SMS template: ' + e.getMessage());
            throw new AuraHandledException('Failed to create SMS template: ' + e.getMessage());
        }
    }

    /**
     * @description Validates template inputs
     * @param templateName The template name
     * @param smsBody The SMS body content
     */
    private static void validateInputs(String templateName, String smsBody) {
        if (String.isBlank(templateName)) {
            throw new AuraHandledException('Template name is required');
        }

        if (String.isBlank(smsBody)) {
            throw new AuraHandledException('SMS body is required');
        }

        if (templateName.length() > 80) {
            throw new AuraHandledException('Template name cannot exceed 80 characters');
        }

        if (smsBody.length() > 1600) {
            throw new AuraHandledException('SMS body cannot exceed 1600 characters');
        }
    }

    /**
     * @description Checks if user has required permissions
     */
    private static void checkPermissions() {
        if (!Schema.sObjectType.SMS_Template__c.isCreateable()) {
            throw new AuraHandledException('You do not have permission to create SMS templates');
        }

        if (
            !Schema.sObjectType.SMS_Template__c.fields.Name.isCreateable() ||
            !Schema.sObjectType.SMS_Template__c.fields.Body__c.isCreateable() ||
            !Schema.sObjectType.SMS_Template__c.fields.Category__c.isCreateable() ||
            !Schema.sObjectType.SMS_Template__c.fields.IsActive__c.isCreateable()
        ) {
            throw new AuraHandledException('You do not have permission to create SMS template fields');
        }

        // Check Folder__c if it exists
        Map<String, Schema.SObjectField> fieldMap = Schema.sObjectType.SMS_Template__c.fields.getMap();
        if (fieldMap.containsKey('Folder__c')) {
            Schema.SObjectField folderField = fieldMap.get('Folder__c');
            if (folderField != null && !folderField.getDescribe().isCreateable()) {
                throw new AuraHandledException('You do not have permission to create SMS template fields');
            }
        }
    }

    /**
     * @description Checks for duplicate template names
     * @param templateName The template name to check
     */
    private static void checkDuplicateTemplate(String templateName) {
        if (!Schema.sObjectType.SMS_Template__c.isAccessible()) {
            throw new AuraHandledException('You do not have access to SMS templates');
        }

        List<SMS_Template__c> existingTemplates = [
            SELECT Id, Name
            FROM SMS_Template__c
            WHERE Name = :templateName.trim()
            LIMIT 1
        ];

        if (!existingTemplates.isEmpty()) {
            throw new AuraHandledException('A template with this name already exists');
        }
    }
}
