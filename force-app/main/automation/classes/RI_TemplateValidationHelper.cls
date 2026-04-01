/**
 * @description Helper class for validating email and SMS templates against recipient types and target objects
 * @author Binod Mishra
 * @date 2025
 */
public with sharing class RI_TemplateValidationHelper {
    /**
     * @description Validates an email template against recipient type and target object
     * @param templateId The email template ID
     * @param recipientType The recipient type (Primary Contact, Primary Producer, Account Manager, etc.)
     * @param targetObject The target object (VRNA__Policy__c, Account, Contact)
     * @return String Validation warning message, or null if valid
     */
    @AuraEnabled
    public static String validateEmailTemplate(String templateId, String recipientType, String targetObject) {
        try {
            if (String.isBlank(templateId) || !Schema.sObjectType.EmailTemplate.isAccessible()) {
                Logger.error('User does not have access to EmailTemplate');
                return null;
            }

            // Get template content
            EmailTemplate template = [
                SELECT Id, Subject, HtmlValue, Body, Markup
                FROM EmailTemplate
                WHERE Id = :templateId
                LIMIT 1
            ];

            String templateContent = getTemplateContent(template);

            return validateTemplateContent(templateContent, recipientType, targetObject);
        } catch (Exception e) {
            Logger.error('Error validating email template: ' + e.getMessage(), e);
            return null;
        }
    }

    /**
     * @description Validates an SMS template against recipient type and target object
     * @param templateId The SMS template ID
     * @param recipientType The recipient type (Contact Mobile, Primary Producer, Account Manager, etc.)
     * @param targetObject The target object (VRNA__Policy__c, Account, Contact)
     * @return String Validation warning message, or null if valid
     */
    @AuraEnabled
    public static String validateSMSTemplate(String templateId, String recipientType, String targetObject) {
        try {
            if (String.isBlank(templateId) || !Schema.sObjectType.SMS_Template__c.isAccessible()) {
                Logger.error('User does not have access to SMS_Template__c');
                return null;
            }

            // Get template content
            SMS_Template__c template = [
                SELECT Id, Body__c
                FROM SMS_Template__c
                WHERE Id = :templateId
                LIMIT 1
            ];

            String templateContent = template.Body__c;

            return validateTemplateContent(templateContent, recipientType, targetObject);
        } catch (Exception e) {
            Logger.error('Error validating SMS template: ' + e.getMessage(), e);
            return null;
        }
    }

    /**
     * @description Validates template content against recipient type and target object
     * @param templateContent The template content (HTML or plain text)
     * @param recipientType The recipient type
     * @param targetObject The target object
     * @return String Validation warning message, or null if valid
     */
    private static String validateTemplateContent(String templateContent, String recipientType, String targetObject) {
        if (String.isBlank(templateContent)) {
            return null;
        }

        List<String> warnings = new List<String>();

        // Check recipient type vs merge field mismatch
        String recipientWarning = validateRecipientTypeMergeFields(templateContent, recipientType);
        if (String.isNotBlank(recipientWarning)) {
            warnings.add(recipientWarning);
        }

        // Check target object vs merge field mismatch
        String objectWarning = validateTargetObjectMergeFields(templateContent, targetObject);
        if (String.isNotBlank(objectWarning)) {
            warnings.add(objectWarning);
        }

        return warnings.isEmpty() ? null : String.join(warnings, '\n');
    }

    /**
     * @description Validates recipient type matches merge fields in template
     * @param templateContent The template content
     * @param recipientType The recipient type
     * @return String Warning message or null
     */
    private static String validateRecipientTypeMergeFields(String templateContent, String recipientType) {
        Boolean hasContactMergeFields = templateContent.contains('[!Contact.');
        Boolean hasUserMergeFields = templateContent.contains('[!User.');

        // User-type recipients (Primary Producer, Account Manager, CSR, Owner)
        List<String> userRecipientTypes = new List<String>{ 'Primary Producer', 'Account Manager', 'CSR', 'Owner' };

        if (userRecipientTypes.contains(recipientType) && hasContactMergeFields) {
            return '⚠️ Warning: Recipient is a ' +
                recipientType +
                ' but template uses Contact merge fields. ' +
                recipientType +
                ' fields should be used instead.';
        } else if (recipientType == 'Primary Contact' && hasUserMergeFields) {
            return '⚠️ Warning: Recipient is Primary Contact but template uses ' +
                recipientType +
                ' merge fields. Primary Contact fields should be used instead.';
        }

        return null;
    }

    /**
     * @description Validates target object matches merge fields in template
     * @param templateContent The template content
     * @param targetObject The target object
     * @return String Warning message or null
     */
    private static String validateTargetObjectMergeFields(String templateContent, String targetObject) {
        Boolean hasPolicyMergeFields = templateContent.contains('[!VRNA__Policy__c.');
        Boolean hasAccountMergeFields = templateContent.contains('[!Account.');

        if (targetObject == 'Account') {
            if (hasPolicyMergeFields) {
                return '⚠️ Warning: Target Object is Account but template uses Policy merge fields. These fields will be empty. Use Account fields instead.';
            }
        } else if (targetObject == 'VRNA__Policy__c' || targetObject == 'VRNA__Change_Request_Endorsement__c') {
            // Policy Change: communication uses Policy; same merge field rules as Policy
            if (hasAccountMergeFields) {
                return '⚠️ Warning: Target Object is ' +
                    (targetObject == 'VRNA__Change_Request_Endorsement__c' ? 'Policy Change' : 'Policy') +
                    ' but template uses Account merge fields. These fields will be empty. Use Policy fields instead.';
            }
        }

        return null;
    }

    /**
     * @description Gets template content from EmailTemplate
     * @param template The EmailTemplate record
     * @return String The template content
     */
    private static String getTemplateContent(EmailTemplate template) {
        return RI_TemplateFilterUtil.getEmailTemplateContent(template);
    }

    /**
     * @description Filters email templates to only show compatible ones based on recipient type and target object
     * @param templates List of email template options (wrapper objects with label, value, recipientType)
     * @param recipientType The selected recipient type
     * @param targetObject The selected target object
     * @return List<Map<String, String>> Filtered list of compatible templates
     */
    @AuraEnabled
    public static List<Map<String, String>> filterCompatibleEmailTemplates(
        List<Map<String, String>> templates,
        String recipientType,
        String targetObject
    ) {
        return RI_TemplateFilterUtil.filterCompatibleEmailTemplates(templates, recipientType, targetObject);
    }
}
