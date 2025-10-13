/**
 * @description Helper class for email template creation logic
 * Handles validation, folder management, and template creation
 */
public with sharing class RI_EmailTemplateCreationHelper {
    /**
     * @description Validates the input parameters for email template creation
     * @param templateName The name of the template
     * @param emailContent The email content
     */
    public static void validateInputs(String templateName, String emailContent) {
        if (String.isBlank(templateName)) {
            throw new RI_EmailTemplateException('Template name is required');
        }
        if (String.isBlank(emailContent)) {
            throw new RI_EmailTemplateException('Email content is required');
        }
    }

    /**
     * @description Checks if user has permission to create email templates
     */
    public static void checkPermissions() {
        if (!Schema.sObjectType.EmailTemplate.isCreateable()) {
            throw new RI_EmailTemplateException('Insufficient permissions to create email templates');
        }
    }

    /**
     * @description Checks for duplicate template names
     * @param templateName The template name to check
     */
    public static void checkDuplicateTemplate(String templateName) {
        List<EmailTemplate> existingTemplates = [
            SELECT Id
            FROM EmailTemplate
            WHERE Name = :templateName
            WITH SECURITY_ENFORCED
            LIMIT 1
        ];

        if (!existingTemplates.isEmpty()) {
            throw new RI_EmailTemplateException(
                'A template with this name already exists. Please choose a different name.'
            );
        }
    }

    /**
     * @description Generates a valid developer name from the template name
     * @param templateName The template name
     * @return String The sanitized developer name
     */
    public static String generateDeveloperName(String templateName) {
        String developerName = templateName.trim().replaceAll('[^a-zA-Z0-9_]', '_');
        return developerName.substring(0, Math.min(developerName.length(), 80));
    }

    /**
     * @description Gets or creates a folder for the email template
     * @return Id The folder ID
     */
    public static Id getOrCreateFolder() {
        Id folderId = RI_UserFolderUtility.getOrCreateUserEmailTemplateFolder();

        if (folderId == null) {
            // In test context, try to find any available email template folder
            if (Test.isRunningTest() && Schema.sObjectType.Folder.isAccessible()) {
                List<Folder> folders = [
                    SELECT Id
                    FROM Folder
                    WHERE Type = 'Email'
                    LIMIT 1
                ];
                if (!folders.isEmpty()) {
                    return folders[0].Id;
                }
            }

            throw new RI_EmailTemplateException(
                'No email template folders are available. Please contact your administrator to set up email template folders.'
            );
        }

        return folderId;
    }

    /**
     * @description Creates an EmailTemplate record with the provided parameters
     * @param templateName The template name
     * @param developerName The developer name
     * @param templateDescription The template description
     * @param emailContent The email content
     * @param emailSubject The email subject
     * @param folderId The folder ID
     * @return EmailTemplate The created template record
     */
    @SuppressWarnings('PMD.ExcessiveParameterList')
    public static EmailTemplate createTemplateRecord(
        String templateName,
        String developerName,
        String templateDescription,
        String emailContent,
        String emailSubject,
        Id folderId
    ) {
        return new EmailTemplate(
            Name = templateName.trim(),
            DeveloperName = developerName,
            Description = String.isBlank(templateDescription) ? null : templateDescription.trim(),
            HtmlValue = RI_EmailTemplateBuilderController.mergeTemplate(emailContent, emailSubject),
            Body = emailContent,
            IsActive = true,
            TemplateType = 'custom',
            Subject = String.isBlank(emailSubject) ? 'Email Template' : emailSubject.trim(),
            FolderId = folderId
        );
    }

    /**
     * @description Handles DML exceptions and returns user-friendly error messages
     * @param e The DmlException to handle
     * @return String The user-friendly error message
     */
    public static String handleDmlException(DmlException e) {
        String errorMessage = 'Failed to create email template';
        if (e.getDmlType(0) == StatusCode.DUPLICATE_VALUE) {
            errorMessage = 'A template with this name already exists';
        } else if (e.getDmlType(0) == StatusCode.REQUIRED_FIELD_MISSING) {
            errorMessage = 'Required fields are missing';
        }
        return errorMessage;
    }
}
