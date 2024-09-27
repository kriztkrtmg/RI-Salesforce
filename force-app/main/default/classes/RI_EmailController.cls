@SuppressWarnings('PMD.CognitiveComplexity, PMD.ExcessiveParameterList' )
public with sharing class RI_EmailController {

    @AuraEnabled(cacheable=true)
    public static List<Folder> getEmailTemplateFolders() {
        Id userId = UserInfo.getUserId();
        
        Map<Id, Folder> folderMap = new Map<Id, Folder>([SELECT Id, Name FROM Folder WHERE Type = 'Email' ORDER BY Name]);
    
        Map<Id, UserRecordAccess> folderAccessMap = new Map<Id, UserRecordAccess>([SELECT RecordId, HasReadAccess FROM UserRecordAccess WHERE UserId = :userId AND RecordId IN :folderMap.keySet()]);
    
        for (Id folderId : folderAccessMap.keySet()) {
            if (!folderAccessMap.get(folderId).HasReadAccess) {
                folderMap.remove(folderId);
            }
        }
    
        return folderMap.values();
    }

    @AuraEnabled(cacheable=true)
    public static List<EmailTemplate> getEmailTemplates(Id recordId, Id folderId) {
        String recordSObjectType = recordId.getSObjectType().getDescribe().getName();
        
        List<EmailTemplate> allTemplates = [SELECT Id, Name, Subject, Body, TemplateType, Markup, HtmlValue 
                                            FROM EmailTemplate 
                                            WHERE IsActive = true AND FolderId = :folderId];
        return allTemplates;
    }

    @AuraEnabled(cacheable=true)
    public static String getEmailTemplateAlert(Id recordId, Id templateId) {
        String recordSObjectType = recordId.getSObjectType().getDescribe().getName();

        EmailTemplate template = [SELECT Body, TemplateType, Markup, HtmlValue 
        FROM EmailTemplate 
        WHERE Id = :templateId];
        
        if (template.TemplateType == 'visualforce') {
            String markup = template.Markup;
            Pattern pattern = Pattern.compile('relatedToType="([^"]+)"');
            Matcher matcher = pattern.matcher(markup);
            if (matcher.find()) {
                String relatedToType = matcher.group(1);
                if (relatedToType == recordSObjectType) {
                    return null;
                }
            }
        } else if (template.TemplateType == 'custom' || template.TemplateType == 'text') {
            String body = template.HtmlValue != null ? template.HtmlValue : template.Body;
            if (body.contains('{!')) {
                String objectName = extractObjectName(body);
                if (objectName == recordSObjectType) {
                    return null;
                }
            }
        }            
        
        return 'Selected email template is not supported in this record.';
    }

    private static String extractObjectName(String body) {
        Pattern pattern = Pattern.compile('\\{!(\\w+)(\\.[\\w_]+)?\\}');
        Matcher matcher = pattern.matcher(body);
        if (matcher.find()) {
            return matcher.group(1);
        }
        return null;
    }

    @AuraEnabled(cacheable=true)
    public static String getCurrentUserEmail() {
        User currentUser = [SELECT Email FROM User WHERE Id = :UserInfo.getUserId()];
        return currentUser.Email;
    }

    @AuraEnabled(cacheable=true)
    public static List<Contact> getContactsForRecord(Id recordId) {
        String recordType = recordId.getSObjectType().getDescribe().getName();
        
        if (recordType == 'VRNA__Policy__c') {
            VRNA__Policy__c policy = [SELECT VRNA__Account__c FROM VRNA__Policy__c WHERE Id = :recordId AND VRNA__Account__c != null LIMIT 1];
            if (policy != null) {
                return [SELECT Id, Name, Email FROM Contact WHERE AccountId = :policy.VRNA__Account__c];
            }
        } else if (recordType == 'Account') {
            return [SELECT Id, Name, Email FROM Contact WHERE AccountId = :recordId];
        } else if (recordType == 'Contact') {
            return [SELECT Id, Name, Email FROM Contact WHERE Id = :recordId];
        } else if (recordType == 'VRNA__Change_Request_Endorsement__c') {
            VRNA__Change_Request_Endorsement__c policyChange = [SELECT VRNA__Policy__r.VRNA__Account__c FROM VRNA__Change_Request_Endorsement__c WHERE Id = :recordId AND VRNA__Policy__r.VRNA__Account__c != null LIMIT 1];
            if (policyChange != null) {
                return [SELECT Id, Name, Email FROM Contact WHERE AccountId = :policyChange.VRNA__Policy__r.VRNA__Account__c];
            }
        } else if (recordType == 'Task') {
            Task task = [SELECT WhatId FROM Task WHERE Id = :recordId AND WhatId != null LIMIT 1];
            if (task != null) {
                return getContactsForRecord(task.WhatId);
            }
        }
    
        return new List<Contact>();
    }

    @AuraEnabled(cacheable=true)
    public static String getEmailTemplateContent(Id templateId, Id recordId, Id contactId) {
        EmailTemplate template = [SELECT Id, Name, Markup, Body, HtmlValue, TemplateType FROM EmailTemplate WHERE Id = :templateId LIMIT 1];

        if (template != null) {
            String body;
            List<Messaging.RenderEmailTemplateBodyResult> emails;
            if (template.TemplateType.equals('visualforce')) {
                emails = Messaging.renderEmailTemplate(contactId, recordId, new List<String> {template.Markup});
            } else if(template.TemplateType.equals('custom')) {
                emails = Messaging.renderEmailTemplate(contactId, recordId, new List<String> {template.HtmlValue});
            } else {
                emails = Messaging.renderEmailTemplate(contactId, recordId, new List<String> {template.Body});
            } 
            return emails[0].getMergedBody();            
        }
        return null;
    }

    @AuraEnabled
    public static void sendEmail(String toAddress, String fromAddress, String bccAddress, String ccAddress, String subject, String body, List<String> fileIds, String templateId, Id whatId, Id contactId) {
        Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
        
        if (String.isNotBlank(fromAddress)) {
            if (fromAddress == 'donotreply@renegadeinsurance.com') {
                List<OrgWideEmailAddress> orgWideEmails = [
                    SELECT Id 
                    FROM OrgWideEmailAddress 
                    WHERE Address = :fromAddress 
                    LIMIT 1
                ];

                if (null != orgWideEmails && !orgWideEmails.isEmpty()) {
                    mail.setOrgWideEmailAddressId(orgWideEmails[0].Id);
                }

            } else {
                mail.setReplyTo(fromAddress);
            }
        }
        
        if (String.isNotBlank(bccAddress)) {
            List<String> bccList = new List<String>();
            for (String email : bccAddress.split(',')) {
                bccList.add(email.trim());
            }
            mail.setBccAddresses(bccList);
        }

        if (String.isNotBlank(ccAddress)) {
            List<String> ccList = new List<String>();
            for (String email : ccAddress.split(',')) {
                ccList.add(email.trim());
            }
            mail.setccAddresses(ccList);
        }
       
        if (templateId != null && !String.isEmpty(templateId)) {
            mail.setTemplateId(templateId);
        } else {
            mail.setSubject(subject);
            mail.setHtmlBody(mergeTemplate(body, subject));
        }
        mail.setWhatId(whatId);
        mail.setTargetObjectId(contactId);

        if (fileIds != null && !fileIds.isEmpty()) {
            List<Messaging.EmailFileAttachment> attachments = new List<Messaging.EmailFileAttachment>();
        
            List<ContentVersion> contentVersions = [SELECT VersionData, Title FROM ContentVersion WHERE Id IN :fileIds];
        
            for (ContentVersion contentVersion : contentVersions) {
                Messaging.EmailFileAttachment attachment = new Messaging.EmailFileAttachment();
                attachment.setFileName(contentVersion.Title);
                attachment.setBody(contentVersion.VersionData);
                attachments.add(attachment);
            }
        
            mail.setFileAttachments(attachments);
        }
        
        Messaging.sendEmail(new List<Messaging.SingleEmailMessage>{mail});
    }

    @AuraEnabled
    public static void removeFile(List<String> contentVersionIds) {
        try {
            List<ContentDocument> contentDocs = [SELECT Id FROM ContentDocument WHERE Id IN (SELECT ContentDocumentId FROM ContentVersion WHERE Id IN :contentVersionIds)];
    
            if (!contentDocs.isEmpty()) {
                delete contentDocs;
            }
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }
    private static String mergeTemplate(String body, String subject) {
        try {
            EmailTemplate defaultTemplate = [SELECT Id, HtmlValue FROM EmailTemplate WHERE DeveloperName = 'Renegade_Email_Template'];
    
            Boolean hasImages = Pattern.matches('.*<img[^>]*>.*', body);
            
            if (defaultTemplate != null && hasImages) {
                String htmlValueWithoutImages = body.replaceAll('<img[^>]*>', '');
                return defaultTemplate.HtmlValue.replace('body-here', htmlValueWithoutImages).replace('subject-here', subject);
            } 
            
            return body;
            
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }
    
    
    
}