/**
 * @description       : Utility class for email-related functionality extracted from RI_EmailController.
 *                      Contains pure logic methods so the controller can delegate and stay simple.
 */
@SuppressWarnings('PMD.CognitiveComplexity, PMD.CyclomaticComplexity, PMD.ExcessiveParameterList')
public with sharing class RI_EmailControllerUtils {
    /**
     * @description Fetch email folders accessible to the current user.
     * @return List of folder DTOs containing Id and Name.
     */
    public static List<RI_EmailFolderDto> getEmailFolders() {
        if (!Schema.sObjectType.EmailTemplate.isAccessible() || !Schema.sObjectType.UserRecordAccess.isAccessible()) {
            throw new AuraHandledException('You do not have access to EmailTemplate or UserRecordAccess records');
        }

        Id userId = UserInfo.getUserId();

        List<EmailTemplate> allEmailTemplates = [
            SELECT FolderId, FolderName
            FROM EmailTemplate
            WHERE IsActive = TRUE
            ORDER BY FolderName
        ];

        Map<Id, String> folderIdAndNameMap = new Map<Id, String>();
        for (EmailTemplate template : allEmailTemplates) {
            if (!folderIdAndNameMap.containsKey(template.FolderId)) {
                folderIdAndNameMap.put(template.FolderId, template.FolderName);
            }
        }

        Map<Id, UserRecordAccess> folderAccessMap = new Map<Id, UserRecordAccess>(
            [
                SELECT RecordId, HasReadAccess
                FROM UserRecordAccess
                WHERE UserId = :userId AND RecordId IN :folderIdAndNameMap.keySet()
            ]
        );

        List<RI_EmailFolderDto> emailFolderDtos = new List<RI_EmailFolderDto>();

        for (Id folderId : folderAccessMap.keySet()) {
            if (folderAccessMap.get(folderId).HasReadAccess) {
                emailFolderDtos.add(new RI_EmailFolderDto(folderId, folderIdAndNameMap.get(folderId)));
            }
        }

        emailFolderDtos.sort();
        return emailFolderDtos;
    }

    /**
     * @description Fetch email templates for a folder.
     * @param recordId Context record Id (unused, kept for parity with controller signature).
     * @param folderId Folder Id to fetch templates from.
     * @return List of active email templates in the folder.
     */
    public static List<EmailTemplate> getEmailTemplates(Id recordId, Id folderId) {
        if (!Schema.sObjectType.EmailTemplate.isAccessible()) {
            throw new AuraHandledException('You do not have access to EmailTemplate records');
        }
        List<EmailTemplate> allTemplates = [
            SELECT Id, Name, Subject, Body, TemplateType, Markup, HtmlValue
            FROM EmailTemplate
            WHERE IsActive = TRUE AND FolderId = :folderId
        ];
        return allTemplates;
    }

    /**
     * @description Validate if the template is supported for the record.
     * @param recordId The context record Id.
     * @param templateId The email template Id.
     * @return Null if supported, otherwise an explanatory message.
     */
    public static String getEmailTemplateAlert(Id recordId, Id templateId) {
        String recordSObjectType = recordId.getSObjectType().getDescribe().getName();
        if (!Schema.sObjectType.EmailTemplate.isAccessible()) {
            throw new AuraHandledException('You do not have access to EmailTemplate records');
        }
        EmailTemplate template = [
            SELECT Body, TemplateType, Markup, HtmlValue, RelatedEntityType
            FROM EmailTemplate
            WHERE Id = :templateId
        ];

        if (template.TemplateType == 'visualforce') {
            if (RI_EmailControllerHelper.isVisualforceTemplateSupported(template, recordSObjectType)) {
                return null;
            }
        } else if (template.TemplateType == 'custom' || template.TemplateType == 'text') {
            if (RI_EmailControllerHelper.isCustomOrTextTemplateSupported(template, recordSObjectType)) {
                return null;
            }
        }
        return 'Selected email template is not supported in this record.';
    }

    /**
     * @description Get current user's email address.
     * @return Email of running user.
     */
    public static String getCurrentUserEmail() {
        if (!Schema.sObjectType.User.isAccessible()) {
            throw new AuraHandledException('You do not have access to User records');
        }
        return [SELECT Email FROM User WHERE Id = :UserInfo.getUserId()].Email;
    }

    /**
     * @description Delete ContentDocuments by related ContentVersion Ids.
     * @param contentVersionIds List of ContentVersion Ids.
     */
    public static void removeFile(List<String> contentVersionIds) {
        try {
            if (
                !Schema.sObjectType.ContentDocument.isAccessible() ||
                !Schema.sObjectType.ContentDocument.isDeletable() ||
                !Schema.sObjectType.ContentVersion.isAccessible()
            ) {
                throw new AuraHandledException('You do not have access to ContentDocument or ContentVersion records');
            }
            List<ContentDocument> contentDocs = [
                SELECT Id
                FROM ContentDocument
                WHERE Id IN (SELECT ContentDocumentId FROM ContentVersion WHERE Id IN :contentVersionIds)
            ];

            if (!contentDocs.isEmpty()) {
                delete contentDocs;
            }
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    /**
     * @description Fetch five most recent EmailMessage records for a RelatedToId.
     * @param recordId RelatedToId to filter emails by.
     * @return List of EmailMessage.
     */
    public static List<EmailMessage> getRecentEmailsForRecord(Id recordId) {
        if (recordId == null) {
            return new List<EmailMessage>();
        }
        if (!Schema.sObjectType.EmailMessage.isAccessible()) {
            throw new AuraHandledException('You do not have access to EmailMessage records');
        }
        return [
            SELECT
                Id,
                Subject,
                FromAddress,
                ToAddress,
                CcAddress,
                BccAddress,
                MessageDate,
                Status,
                TextBody,
                HtmlBody,
                CreatedBy.Name
            FROM EmailMessage
            WHERE RelatedToId = :recordId
            ORDER BY MessageDate DESC
            LIMIT 5
        ];
    }

    /**
     * @description Helper to fetch contacts for policy change endorsement record.
     * @param recordId The Id of the policy change endorsement record.
     * @return List of contacts.
     */
    public static List<Contact> getContactsForPolicyChangeEndorsement(Id recordId) {
        if (
            !Schema.sObjectType.VRNA__Change_Request_Endorsement__c.isAccessible() ||
            !Schema.sObjectType.Contact.isAccessible()
        ) {
            throw new AuraHandledException('You do not have access to Change Request Endorsement or Contact records');
        }

        VRNA__Change_Request_Endorsement__c policyChange = [
            SELECT VRNA__Policy__r.VRNA__Account__c
            FROM VRNA__Change_Request_Endorsement__c
            WHERE Id = :recordId AND VRNA__Policy__r.VRNA__Account__c != NULL
        ];

        if (policyChange != null) {
            return [
                SELECT Id, Name, Email, IsPrimaryContact__c
                FROM Contact
                WHERE AccountId = :policyChange.VRNA__Policy__r.VRNA__Account__c AND Email != NULL
                ORDER BY IsPrimaryContact__c DESC NULLS LAST, CreatedDate DESC
            ];
        }
        return new List<Contact>();
    }
}
