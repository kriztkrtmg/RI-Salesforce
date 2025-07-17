/**
 * @description       : Service class for email template operations. Handles template retrieval, validation, and content rendering.
 * @author            : Arijeet
 * @group             : Email Management
 * @last modified on  : 07-18-2025
 * @last modified by  : Arijeet
**/
public with sharing class RI_EmailTemplateService {

    /**
     * @description : Fetches all available email templates for a given record, regardless of folder.
     *                This method gets templates from all accessible folders and filters them by record type compatibility.
     * @param recordId The Id of the record (e.g., Policy) to fetch templates for.
     * @return List<EmailTemplate> - List of all email templates that are available for the record type.
     */
    @AuraEnabled(cacheable=true)
    public static List<EmailTemplate> getAllAvailableEmailTemplates(Id recordId) {
        if (!Schema.sObjectType.EmailTemplate.isAccessible()) {
            throw new AuraHandledException('You do not have access to EmailTemplate records');
        }

        String recordSObjectType = recordId.getSObjectType().getDescribe().getName();
        List<EmailTemplate> allTemplates = getAllTemplates();
        List<EmailTemplate> filteredTemplates = filterTemplatesByRecordType(allTemplates, recordSObjectType);

        // Additional filtering based on policy-specific conditions
        if (recordSObjectType == 'VRNA__Policy__c') {
            filteredTemplates = filterTemplatesByPolicyConditions(filteredTemplates, recordId);
        }

        // Get private folder IDs for current user
        Set<Id> privateFolderIds = getCurrentUserPrivateFolderIds();

        // Prefix template names for private folders
        for (EmailTemplate t : filteredTemplates) {
            if (privateFolderIds.contains(t.FolderId)) {
                t.Name = 'PRIVATE: ' + t.Name;
            }
        }

        return filteredTemplates;
    }

    /**
     * @description : Checks if a template is from a mortgage folder by template ID.
     * @param templateId The Id of the email template to check.
     * @return Boolean True if the template is from a mortgage folder.
     */
    @AuraEnabled(cacheable=true)
    public static Boolean checkTemplateMortgageFolder(Id templateId) {
        if (!Schema.sObjectType.EmailTemplate.isAccessible()) {
            throw new AuraHandledException('You do not have access to EmailTemplate records');
        }

        EmailTemplate template = [
            SELECT Id, Name, FolderName
            FROM EmailTemplate
            WHERE Id = :templateId
        ];

        return isTemplateFromMortgageFolder(template);
    }


    /**
     * @description : Fetches the content of an email template.
     * @param templateId The Id of the email template to fetch content for.
     * @param recordId The Id of the record (e.g., Policy) to fetch template content for.
     * @param contactId The Id of the contact to fetch template content for.
     * @return String - JSON string containing both subject and body of the email template.
     */
    @AuraEnabled(cacheable=true)
    public static String getEmailTemplateContent(Id templateId, Id recordId, Id contactId) {
        try {
            Messaging.SingleEmailMessage result = Messaging.renderStoredEmailTemplate(
                templateId,
                contactId,
                recordId
            );
            // Return both subject and body as JSON
            Map<String, String> templateContent = new Map<String, String>();
            templateContent.put('subject', result.getSubject());
            templateContent.put('body', result.getHtmlBody());

            return JSON.serialize(templateContent);
        } catch (Exception ex) {
            throw new AuraHandledException('Error rendering template: ' + ex.getMessage());
        }
    }

    /**
     * @description : Gets templates by folder ID.
     * @param folderId The folder ID to get templates for.
     * @return List<EmailTemplate> List of templates in the folder.
     */
    private static List<EmailTemplate> getTemplatesByFolder(Id folderId) {
        return [
            SELECT Id, Name, Subject, Body, TemplateType, Markup, HtmlValue, RelatedEntityType
            FROM EmailTemplate
            WHERE IsActive = TRUE AND FolderId = :folderId
        ];
    }

    /**
     * @description : Gets all active email templates from all accessible folders.
     * @return List<EmailTemplate> List of all active templates.
     */
    private static List<EmailTemplate> getAllTemplates() {
        return [
            SELECT Id, Name, Subject, Body, TemplateType, Markup, HtmlValue, RelatedEntityType, FolderId, FolderName
            FROM EmailTemplate
            WHERE IsActive = TRUE
            ORDER BY FolderName, Name
        ];
    }

    /**
     * @description : Gets a template by ID.
     * @param templateId The template ID to retrieve.
     * @return EmailTemplate The template record.
     */
    private static EmailTemplate getTemplateById(Id templateId) {
        return [
            SELECT Body, TemplateType, Markup, HtmlValue, RelatedEntityType
            FROM EmailTemplate
            WHERE Id = :templateId
        ];
    }

    /**
     * @description : Filters templates by record type compatibility.
     * @param templates List of templates to filter.
     * @param recordSObjectType The record type to check compatibility for.
     * @return List<EmailTemplate> Filtered list of compatible templates.
     */
    private static List<EmailTemplate> filterTemplatesByRecordType(List<EmailTemplate> templates, String recordSObjectType) {
        List<EmailTemplate> availableTemplates = new List<EmailTemplate>();

        for (EmailTemplate template : templates) {
            // Use the same validation logic as validateTemplateForRecord
            if (validateTemplateForRecord(template, recordSObjectType)) {
                availableTemplates.add(template);
            }
        }

        return availableTemplates;
    }

    /**
     * @description : Validates if a template is supported for a given record type.
     * @param template The email template to validate.
     * @param recordSObjectType The record type to validate against.
     * @return Boolean True if the template is supported for the record type.
     */
    private static Boolean validateTemplateForRecord(EmailTemplate template, String recordSObjectType) {
        if (template.TemplateType == 'visualforce') {
            return RI_EmailControllerHelper.isVisualforceTemplateSupported(template, recordSObjectType);
        } else if (template.TemplateType == 'custom' || template.TemplateType == 'text') {
            return RI_EmailControllerHelper.isCustomOrTextTemplateSupported(template, recordSObjectType);
        }
        return false;
    }

    /**
     * @description : Determines if a template is from a mortgage folder based on folder name.
     * @param template The email template to check.
     * @return Boolean True if the template is from a mortgage folder.
     */
    private static Boolean isTemplateFromMortgageFolder(EmailTemplate template) {
        if (template.FolderName == null) {
            return false;
        }

        String folderName = template.FolderName.toLowerCase();
        return folderName.contains('mortgage');
    }

    /**
     * @description : Determines if a template is from a mortgage folder based on folder name.
     * @param template The email template to check.
     * @return Boolean True if the template is from a mortgage folder.
     */
    private static Boolean isTemplateFromCommissionFolder(EmailTemplate template) {
        if (template.FolderName == null) {
            return false;
        }

        String folderName = template.FolderName.toLowerCase();
        return folderName.contains('commission');
    }

    /**
     * @description : Filters templates based on policy-specific conditions like payment method.
     * @param templates List of templates to filter.
     * @param policyId The policy ID to check conditions against.
     * @return List<EmailTemplate> Filtered list of compatible templates.
     */
    private static List<EmailTemplate> filterTemplatesByPolicyConditions(List<EmailTemplate> templates, Id policyId) {
        if (!Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
            return templates; // Return all templates if we can't access policy
        }

        VRNA__Policy__c policy = [
            SELECT Id, Payment_Type__c, VRNA__Billing_Type__c, Pay_Mode__c,
                   VRNA__Policy_Type__c, VRNA__Department__c, Days_Between_Bind_Submit__c
            FROM VRNA__Policy__c
            WHERE Id = :policyId
        ];

        List<EmailTemplate> compatibleTemplates = new List<EmailTemplate>();

        for (EmailTemplate template : templates) {
            if (isTemplateCompatibleWithPolicy(template, policy)) {
                compatibleTemplates.add(template);
            }
        }

        return compatibleTemplates;
    }

    /**
     * @description : Checks if a template is compatible with the given policy based on payment method and other conditions.
     * @param template The email template to check.
     * @param policy The policy record to check against.
     * @return Boolean True if the template is compatible with the policy.
     */
    private static Boolean isTemplateCompatibleWithPolicy(EmailTemplate template, VRNA__Policy__c policy) {
        // Check if template is from mortgage folder
        Boolean isFromMortgageFolder = isTemplateFromMortgageFolder(template);
        Boolean isFromCommissionFolder = isTemplateFromCommissionFolder(template);

        if (isFromMortgageFolder) {
            // Mortgage templates require Payment_Type__c to be 'Mortgagee Pay'
            return policy.Payment_Type__c == 'Mortgagee Pay';
        }
        if (isFromCommissionFolder) {
            // Commission templates require Days_Between_Bind_Submit__c to be between 0 and 5
            return policy.Days_Between_Bind_Submit__c != null &&
            policy.Days_Between_Bind_Submit__c <= 5 &&
            policy.Days_Between_Bind_Submit__c > 0;
        }

        return true;
    }

    /**
     * @description : Gets the private folder IDs for the current user.
     * @return Set<Id> The private folder IDs for the current user.
     */
    private static Set<Id> getCurrentUserPrivateFolderIds() {
        Set<Id> privateFolderIds = new Set<Id>();
        if (Schema.sObjectType.Folder.isAccessible()) {
            for (Folder f : [
                SELECT Id FROM Folder
                WHERE AccessType = 'Hidden' AND CreatedById = :UserInfo.getUserId()
            ]) {
                privateFolderIds.add(f.Id);
            }
        }
        return privateFolderIds;
    }
}