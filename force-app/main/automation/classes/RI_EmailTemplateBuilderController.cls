/**
 * @description Controller for Email Template Builder LWC
 *              Handles merge fields retrieval and email template creation
 * @author Renegade
 * @date 2025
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
        /** @description Email content */
        @AuraEnabled
        public String emailContent;
        /** @description Email subject */
        @AuraEnabled
        public String emailSubject;
        /** @description Recipient type */
        @AuraEnabled
        public String recipientType;
        /** @description Target object type */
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
            if (
                targetObjectType == 'VRNA__Policy__c' ||
                targetObjectType == 'Policy' ||
                targetObjectType == 'VRNA__Change_Request_Endorsement__c'
            ) {
                // Policy Change: communication uses Policy for sender/recipient and merge fields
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
     * @param lifecycleStage Lifecycle stage for folder selection (optional)
     * @param useHeaderFooter Whether to use header/footer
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
        String targetObjectType,
        String lifecycleStage,
        Boolean useHeaderFooter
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
            Id folderId = RI_EmailTemplateFolderUtility.getFolderByLifecycleStage(lifecycleStage);

            // Create template record
            EmailTemplate emailTemplate = RI_EmailTemplateCreationHelper.createTemplateRecord(
                templateName,
                developerName,
                templateDescription,
                emailContent,
                emailSubject,
                folderId,
                useHeaderFooter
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
     * @description Merge template with default template wrapper
     * @param body Email body content
     * @param subject Email subject
     * @param useHeaderFooter Whether to use header/footer
     * @return String Processed HTML content with template wrapper
     */
    @AuraEnabled(cacheable=false)
    public static String mergeTemplate(String body, String subject, Boolean useHeaderFooter) {
        try {
            // Check if body already contains complete HTML structure
            Boolean isCompleteHtml =
                body != null &&
                body.toLowerCase().contains('<html') &&
                body.toLowerCase().contains('<body');

            // If body is already a complete HTML document, never wrap it
            if (isCompleteHtml) {
                Logger.info('Body already contains complete HTML structure - returning as-is');
                return body;
            }

            // If not using wrapper, return body as-is
            if (useHeaderFooter == false) {
                return body;
            }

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
                // Use the template wrapper for consistent preview (keep images intact)
                return defaultTemplate.HtmlValue.replace('body-here', body).replace('subject-here', subject);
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
