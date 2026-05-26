/**
 * @description Controller for SMS Template Builder LWC
 *              Handles SMS template creation (reuses email template builder for merge fields)
 * @author Renegade
 * @date 2025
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
                // If no folder specified, use 'Public' instead of 'Custom'
                String folderValue = String.isBlank(folder) ? 'Public' : folder;
                smsTemplate.put('Folder__c', folderValue);
                Logger.info('SMS template folder set to: ' + folderValue);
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
     * @description Fetches an existing SMS template's editable fields. Used by the
     *              builder when opened in edit mode. Mirrors the email-side
     *              getEmailTemplateById shape so the LWC layer can stay symmetric.
     * @param templateId Id of the SMS_Template__c to load.
     * @return Map of editable fields keyed by camelCase name expected by the builder LWC.
     */
    @AuraEnabled(cacheable=false)
    public static Map<String, Object> getSmsTemplateForEdit(String templateId) {
        try {
            if (String.isBlank(templateId)) {
                throw new AuraHandledException('Template Id is required.');
            }
            if (!Schema.sObjectType.SMS_Template__c.isAccessible()) {
                throw new AuraHandledException('You do not have access to SMS_Template__c records.');
            }
            // Folder__c may be absent from older orgs — check the field map.
            Boolean hasFolderField = Schema.sObjectType.SMS_Template__c.fields.getMap().containsKey('Folder__c');
            String selectClause =
                'SELECT Id, Name, Body__c, Category__c, IsActive__c' +
                (hasFolderField ? ', Folder__c' : '') +
                ' FROM SMS_Template__c WHERE Id = :templateId LIMIT 1';
            List<SMS_Template__c> templates = Database.query(selectClause);
            if (templates.isEmpty()) {
                throw new AuraHandledException('SMS template not found.');
            }
            SMS_Template__c t = templates[0];
            Map<String, Object> result = new Map<String, Object>{
                'id' => t.Id,
                'templateName' => t.Name,
                'smsBody' => t.Body__c,
                'category' => t.Category__c
            };
            if (hasFolderField) {
                result.put('folder', String.valueOf(t.get('Folder__c')));
            }
            return result;
        } catch (AuraHandledException e) {
            throw e;
        } catch (Exception e) {
            throw new AuraHandledException('Failed to load SMS template: ' + e.getMessage());
        }
    }

    /**
     * @description Updates an existing SMS template. Mirrors createSmsTemplate but
     *              issues an UPDATE on the existing record. Folder + Category are
     *              passed through; Name and Body are validated for length the same
     *              way as create.
     */
    @AuraEnabled
    @SuppressWarnings('PMD.ExcessiveParameterList')
    public static String updateSmsTemplate(
        String templateId,
        String templateName,
        String smsBody,
        String folder,
        String category
    ) {
        try {
            if (String.isBlank(templateId)) {
                throw new AuraHandledException('Template Id is required.');
            }
            if (!Schema.sObjectType.SMS_Template__c.isUpdateable()) {
                throw new AuraHandledException('You do not have update access to SMS_Template__c.');
            }
            validateInputs(templateName, smsBody);
            List<SMS_Template__c> templates = [SELECT Id FROM SMS_Template__c WHERE Id = :templateId LIMIT 1];
            if (templates.isEmpty()) {
                throw new AuraHandledException('SMS template not found.');
            }
            SMS_Template__c t = templates[0];
            t.Name = templateName.trim();
            t.Body__c = smsBody.trim();
            t.Category__c = String.isBlank(category) ? 'General' : category;
            if (Schema.sObjectType.SMS_Template__c.fields.getMap().containsKey('Folder__c')) {
                t.put('Folder__c', String.isBlank(folder) ? 'Public' : folder);
            }
            update t;
            return t.Id;
        } catch (AuraHandledException e) {
            throw e;
        } catch (Exception e) {
            Logger.error('Failed to update SMS template: ' + e.getMessage());
            throw new AuraHandledException('Failed to update SMS template: ' + e.getMessage());
        }
    }

    /**
     * @description Returns the ACTIVE automations currently using this SMS template
     *              (joined via SMS_Automation__c → Communication_Automation__c.Is_Active__c).
     *              Inactive automations are excluded — deleting a template referenced only
     *              by inactive automations is allowed since those won't fire and the orphan
     *              reference can't break a send. Mirrors getAutomationsUsingTemplate on the
     *              email side.
     */
    @AuraEnabled(cacheable=false)
    public static List<Map<String, String>> getAutomationsUsingSmsTemplate(String templateId) {
        List<Map<String, String>> result = new List<Map<String, String>>();
        if (String.isBlank(templateId)) {
            return result;
        }
        if (!Schema.sObjectType.SMS_Automation__c.isAccessible()) {
            return result;
        }
        for (SMS_Automation__c row : [
            SELECT Communication_Automation__c, Communication_Automation__r.Name
            FROM SMS_Automation__c
            WHERE SMS_Template__c = :templateId AND Communication_Automation__r.Is_Active__c = TRUE
        ]) {
            if (row.Communication_Automation__c == null) {
                continue;
            }
            result.add(
                new Map<String, String>{
                    'automationId' => String.valueOf(row.Communication_Automation__c),
                    'automationName' => row.Communication_Automation__r != null
                        ? row.Communication_Automation__r.Name
                        : ''
                }
            );
        }
        return result;
    }

    /**
     * @description Deletes an SMS template after a pre-check that no ACTIVE automation
     *              currently references it. Throws AuraHandledException listing the
     *              offending automations when the template is in use by active ones.
     */
    @AuraEnabled
    public static void deleteSmsTemplate(String templateId) {
        try {
            if (String.isBlank(templateId)) {
                throw new AuraHandledException('Template Id is required.');
            }
            if (!Schema.sObjectType.SMS_Template__c.isDeletable()) {
                throw new AuraHandledException('You do not have delete access to SMS_Template__c.');
            }
            List<Map<String, String>> users = getAutomationsUsingSmsTemplate(templateId);
            if (!users.isEmpty()) {
                List<String> names = new List<String>();
                for (Map<String, String> u : users) {
                    names.add(u.get('automationName'));
                }
                throw new AuraHandledException(
                    'Cannot delete — template is used by ' +
                        users.size() +
                        ' automation' +
                        (users.size() == 1 ? '' : 's') +
                        ': ' +
                        String.join(names, ', ')
                );
            }
            SMS_Template__c t = new SMS_Template__c(Id = templateId);
            delete t;
        } catch (AuraHandledException e) {
            throw e;
        } catch (Exception e) {
            Logger.error('Failed to delete SMS template: ' + e.getMessage());
            throw new AuraHandledException('Failed to delete SMS template: ' + e.getMessage());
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
        if (
            !Schema.sObjectType.SMS_Template__c.isCreateable() ||
            !Schema.sObjectType.SMS_Template__c.fields.Name.isCreateable() ||
            !Schema.sObjectType.SMS_Template__c.fields.Body__c.isCreateable() ||
            !Schema.sObjectType.SMS_Template__c.fields.Category__c.isCreateable() ||
            !Schema.sObjectType.SMS_Template__c.fields.IsActive__c.isCreateable()
        ) {
            throw new AuraHandledException('You do not have permission to create SMS template fields');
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
