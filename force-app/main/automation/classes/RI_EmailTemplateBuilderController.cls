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
            // Add recipient fields using actual object names
            if (isUserRecipientType(recipientType)) {
                mergeFields.addAll(RI_FieldMerger.getAvailableMergeFields('User'));
            } else if (isContactRecipientType(recipientType)) {
                mergeFields.addAll(RI_FieldMerger.getAvailableMergeFields('Contact'));
            }

            // Add target object fields using actual object names
            if (targetObjectType == 'VRNA__Policy__c' || targetObjectType == 'Policy') {
                mergeFields.addAll(RI_FieldMerger.getAvailableMergeFields('VRNA__Policy__c'));
                mergeFields.addAll(RI_FieldMerger.getAvailableMergeFields('Account'));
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
    public static String createEmailTemplate(
        String templateName,
        String templateDescription,
        String emailContent,
        String emailSubject,
        String recipientType,
        String targetObjectType
    ) {
        try {
            // Validate input data
            if (String.isBlank(templateName)) {
                throw new AuraHandledException('Template name is required');
            }
            if (String.isBlank(emailContent)) {
                throw new AuraHandledException('Email content is required');
            }
            // Check if user has permission to create email templates
            if (!Schema.sObjectType.EmailTemplate.isCreateable()) {
                throw new AuraHandledException('Insufficient permissions to create email templates');
            }

            // Check for duplicate template names
            List<EmailTemplate> existingTemplates = [
                SELECT Id
                FROM EmailTemplate
                WHERE Name = :templateName
                WITH SECURITY_ENFORCED
                LIMIT 1
            ];

            if (!existingTemplates.isEmpty()) {
                throw new AuraHandledException(
                    'A template with this name already exists. Please choose a different name.'
                );
            }

            // Create email template record
            String developerName = templateName.trim().replaceAll('[^a-zA-Z0-9_]', '_');
            developerName = developerName.substring(0, Math.min(developerName.length(), 80));

            // Get the Renegade Automation Templates folder
            List<Folder> automationFolders = [
                SELECT Id
                FROM Folder
                WHERE Name = 'Renegade Automation Templates' AND Type = 'Email'
                WITH SECURITY_ENFORCED
                LIMIT 1
            ];

            Id folderId;
            if (automationFolders.isEmpty()) {
                // If folder doesn't exist, try to find the default email templates folder
                List<Folder> defaultFolders = [
                    SELECT Id
                    FROM Folder
                    WHERE Type = 'Email'
                    WITH SECURITY_ENFORCED
                    LIMIT 1
                ];
                if (defaultFolders.isEmpty()) {
                    throw new AuraHandledException('No email template folders found');
                }
                folderId = defaultFolders[0].Id;
            } else {
                folderId = automationFolders[0].Id;
            }

            // Save the template HTML as-is without merging fields
            EmailTemplate emailTemplate = new EmailTemplate(
                Name = templateName.trim(),
                DeveloperName = developerName,
                Description = String.isBlank(templateDescription) ? null : templateDescription.trim(),
                HtmlValue = mergeTemplate(emailContent, emailSubject), // Save the HTML content as-is with merge fields
                Body = emailContent, // Keep Body for compatibility
                IsActive = true,
                TemplateType = 'custom', // Use text template type (supports HTML but doesn't require letterhead)
                Subject = String.isBlank(emailSubject) ? 'Email Template' : emailSubject.trim(),
                FolderId = folderId
            );

            insert emailTemplate;

            return emailTemplate.Id;
        } catch (DmlException e) {
            String errorMessage = 'Failed to create email template';
            if (e.getDmlType(0) == StatusCode.DUPLICATE_VALUE) {
                errorMessage = 'A template with this name already exists';
            } else if (e.getDmlType(0) == StatusCode.REQUIRED_FIELD_MISSING) {
                errorMessage = 'Required fields are missing';
            }
            throw new AuraHandledException(errorMessage);
        } catch (Exception e) {
            throw new AuraHandledException('Failed to create email template: ' + e.getMessage());
        }
    }

    /**
     * Merge template content with actual SObject records
     * @param body Email body content
     * @param subject Email subject
     * @param contactRecord Contact record (optional)
     * @param userRecord User record (optional)
     * @param policyRecord VRNA__Policy__c record (optional)
     * @param accountRecord Account record (optional)
     * @return String Processed HTML content
     */
    @AuraEnabled(cacheable=false)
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

    @AuraEnabled(cacheable=false)
    public static String mergeTemplate(String body, String subject) {
        try {
            if (!Schema.sObjectType.EmailTemplate.isAccessible()) {
                throw new AuraHandledException('You do not have access to EmailTemplate records');
            }

            EmailTemplate defaultTemplate = [
                SELECT Id, HtmlValue
                FROM EmailTemplate
                WHERE DeveloperName = 'Renegade_Email_Template'
            ];
            if (defaultTemplate != null) {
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
            throw new AuraHandledException(e.getMessage());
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
