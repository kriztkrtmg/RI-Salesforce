/**
 * @description Controller for Email Template Builder LWC
 *              Handles merge fields retrieval and email template creation
 * @author Renegade
 */
public with sharing class RI_EmailTemplateBuilderController {
    /**
     * @description Wrapper class for email template data
     */
    public class EmailTemplateData {
        @AuraEnabled
        public String templateName;
        @AuraEnabled
        public String templateDescription;
        @AuraEnabled
        public String emailContent;
        @AuraEnabled
        public String emailSubject;
        @AuraEnabled
        public String recipientType;
        @AuraEnabled
        public String targetObjectType;
    }

    /**
     * @description Gets available merge fields based on recipient and target object types
     * @param recipientType Type of recipient (User, Contact)
     * @param targetObjectType Type of target record (Policy, Account, etc.)
     * @return List<Map<String, Object>> List of merge fields with metadata
     */
    @AuraEnabled(cacheable=true)
    public static List<Map<String, Object>> getMergeFields(String recipientType, String targetObjectType) {
        List<Map<String, Object>> mergeFields = new List<Map<String, Object>>();

        try {
            Logger.info(
                'Getting merge fields for recipient type: ' +
                    recipientType +
                    ' and target object type: ' +
                    targetObjectType
            );

            // Add recipient fields using actual object names
            if (isUserRecipientType(recipientType)) {
                mergeFields.addAll(RI_FieldMerger.getAvailableMergeFields('User'));
            } else if (isContactRecipientType(recipientType)) {
                mergeFields.addAll(RI_FieldMerger.getAvailableMergeFields('Contact'));
            }

            // Add target object fields using actual object names
            if (targetObjectType == 'VRNA__Policy__c' || targetObjectType == 'Policy') {
                mergeFields.addAll(RI_FieldMerger.getAvailableMergeFields('VRNA__Policy__c'));
            } else if (targetObjectType == 'Account') {
                mergeFields.addAll(RI_FieldMerger.getAvailableMergeFields('Account'));
            }

            // Add common system fields using the field merger
            mergeFields.addAll(RI_FieldMerger.getAvailableMergeFields('System'));
        } catch (Exception e) {
            throw new AuraHandledException('Failed to load merge fields: ' + e.getMessage());
        }

        return mergeFields;
    }

    /**
     * @description Creates a new email template
     * @param templateName Name of the template
     * @param templateDescription Description of the template
     * @param emailContent HTML content of the email
     * @param emailSubject Subject line of the email
     * @param recipientType Type of recipient (Contact, User, etc.)
     * @param targetObjectType Type of target object (Policy, Account, etc.)
     * @return String ID of the created template
     */
    @AuraEnabled
    @SuppressWarnings('PMD.ExcessiveParameterList')
    public static String createEmailTemplate(
        String templateName,
        String templateDescription,
        String emailContent,
        String emailSubject,
        String recipientType,
        String targetObjectType
    ) {
        try {
            if (!Schema.sObjectType.EmailTemplate.isCreateable()) {
                return null;
            }
            // Validate inputs
            RI_EmailTemplateCreationHelper.validateInputs(templateName, emailContent);

            // Check permissions
            RI_EmailTemplateCreationHelper.checkPermissions();

            // Check for duplicates
            RI_EmailTemplateCreationHelper.checkDuplicateTemplate(templateName);

            // Generate developer name
            String developerName = RI_EmailTemplateCreationHelper.generateDeveloperName(templateName);

            // Get or create folder
            Id folderId = RI_EmailTemplateCreationHelper.getOrCreateFolder();

            // Create template record
            EmailTemplate emailTemplate = RI_EmailTemplateCreationHelper.createTemplateRecord(
                templateName,
                developerName,
                templateDescription,
                emailContent,
                emailSubject,
                folderId
            );

            insert emailTemplate;

            return emailTemplate.Id;
        } catch (RI_EmailTemplateException e) {
            throw e;
        } catch (DmlException e) {
            String errorMessage = RI_EmailTemplateCreationHelper.handleDmlException(e);
            throw new AuraHandledException(errorMessage);
        } catch (Exception e) {
            throw new AuraHandledException('Failed to create email template: ' + e.getMessage());
        }
    }

    /**
     * @description Merge template content with actual SObject records
     * @param body Email body content
     * @param subject Email subject
     * @param contactRecord Contact record (optional)
     * @param userRecord User record (optional)
     * @param policyRecord VRNA__Policy__c record (optional)
     * @param accountRecord Account record (optional)
     * @return String Processed HTML content
     */
    @AuraEnabled(cacheable=false)
    @SuppressWarnings('PMD.ExcessiveParameterList')
    public static String mergeTemplateWithRecords(
        String body,
        String subject,
        Contact contactRecord,
        User userRecord,
        VRNA__Policy__c policyRecord,
        Account accountRecord
    ) {
        try {
            if (!Schema.sObjectType.EmailTemplate.isAccessible()) {
                throw new AuraHandledException('You do not have access to EmailTemplate records');
            }

            // Use the field merger to merge the template with actual records
            String mergedBody = RI_FieldMerger.mergeTemplate(
                body,
                contactRecord,
                userRecord,
                policyRecord,
                accountRecord
            );

            EmailTemplate defaultTemplate = [
                SELECT Id, HtmlValue
                FROM EmailTemplate
                WHERE DeveloperName = 'Renegade_Email_Template'
            ];
            if (defaultTemplate != null) {
                // Always use the template wrapper for consistent preview
                String processedBody = mergedBody;
                Boolean hasImages = Pattern.compile('<img[^>]*>').matcher(mergedBody).find();
                if (hasImages) {
                    // Remove images if present
                    processedBody = mergedBody.replaceAll('<img[^>]*>', '');
                }
                return defaultTemplate.HtmlValue.replace('body-here', processedBody).replace('subject-here', subject);
            }
            return mergedBody;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    /**
     * @description Merge template with default template wrapper
     * @param body Email body content
     * @param subject Email subject
     * @return String Processed HTML content with template wrapper
     */
    @AuraEnabled(cacheable=false)
    public static String mergeTemplate(String body, String subject) {
        try {
            if (!Schema.sObjectType.EmailTemplate.isAccessible()) {
                throw new AuraHandledException('You do not have access to EmailTemplate records');
            }

            List<EmailTemplate> defaultTemplates = [
                SELECT Id, HtmlValue
                FROM EmailTemplate
                WHERE DeveloperName = 'Renegade_Email_Template'
                LIMIT 1
            ];
            if (!defaultTemplates.isEmpty()) {
                EmailTemplate defaultTemplate = defaultTemplates[0];
                // Always use the template wrapper for consistent preview
                String processedBody = body;
                Boolean hasImages = Pattern.compile('<img[^>]*>').matcher(body).find();
                if (hasImages) {
                    // Remove images if present
                    processedBody = body.replaceAll('<img[^>]*>', '');
                }
                return defaultTemplate.HtmlValue.replace('body-here', processedBody).replace('subject-here', subject);
            }
            return body;
        } catch (Exception e) {
            // If template lookup fails, just return the body as-is
            // This is expected in test contexts where the default template may not exist
            return body;
        }
    }

    /**
     * @description Determines if a recipient type should use User fields
     * @param recipientType The recipient type value
     * @return Boolean True if it should use User fields
     */
    private static Boolean isUserRecipientType(String recipientType) {
        if (String.isBlank(recipientType)) {
            return false;
        }

        // User-related recipient types (these are typically internal users/staff)
        Set<String> userRecipientTypes = new Set<String>{
            'User',
            'Primary Producer',
            'Account Manager',
            'Owner',
            'Producer',
            'Sub-Producer',
            'Account Manager',
            'Customer Service Representative',
            'CSR'
        };

        return userRecipientTypes.contains(recipientType);
    }

    /**
     * @description Determines if a recipient type should use Contact fields
     * @param recipientType The recipient type value
     * @return Boolean True if it should use Contact fields
     */
    private static Boolean isContactRecipientType(String recipientType) {
        if (String.isBlank(recipientType)) {
            return false;
        }

        // Contact-related recipient types (these are typically external contacts/clients)
        Set<String> contactRecipientTypes = new Set<String>{
            'Contact',
            'Primary Contact',
            'Insured',
            'Client',
            'Customer'
        };

        return contactRecipientTypes.contains(recipientType);
    }
}
