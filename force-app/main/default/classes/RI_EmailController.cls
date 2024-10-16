@SuppressWarnings('PMD.CognitiveComplexity, PMD.ExcessiveParameterList')
public with sharing class RI_EmailController {
	@AuraEnabled(cacheable=true)
	public static List<Folder> getEmailTemplateFolders() {
		Id userId = UserInfo.getUserId();

		Map<Id, Folder> folderMap = new Map<Id, Folder>(
			[SELECT Id, Name FROM Folder WHERE Type = 'Email' ORDER BY Name]
		);

		Map<Id, UserRecordAccess> folderAccessMap = new Map<Id, UserRecordAccess>(
			[
				SELECT RecordId, HasReadAccess
				FROM UserRecordAccess
				WHERE UserId = :userId AND RecordId IN :folderMap.keySet()
			]
		);

		for (Id folderId : folderAccessMap.keySet()) {
			if (!folderAccessMap.get(folderId).HasReadAccess) {
				folderMap.remove(folderId);
			}
		}
		return folderMap.values();
	}
	
	@AuraEnabled(cacheable=true)
	public static List<RI_EmailFolderDto> getEmailFolders() {
		Id userId = UserInfo.getUserId();

		Map<Id, Folder> folderMap = new Map<Id, Folder>(
			[SELECT Id, Name FROM Folder WHERE Type = 'Email' ORDER BY Name]
		);

		Map<Id, UserRecordAccess> folderAccessMap = new Map<Id, UserRecordAccess>(
			[
				SELECT RecordId, HasReadAccess
				FROM UserRecordAccess
				WHERE UserId = :userId AND RecordId IN :folderMap.keySet()
			]
		);

		for (Id folderId : folderAccessMap.keySet()) {
			if (!folderAccessMap.get(folderId).HasReadAccess) {
				folderMap.remove(folderId);
			}
		}

		List<EmailTemplate> emailTemplates = 
		[
			SELECT FolderId, FolderName 
			FROM EmailTemplate WHERE CreatedById =:userId
		];

		Map<Id,String> emailFolderIdAndNameMap = new Map<Id,String>();

		if(emailTemplates != null && emailTemplates.size() > 0){
			
			for (EmailTemplate template : emailTemplates) {
				if (!emailFolderIdAndNameMap.containsKey(template.FolderId)) {
					emailFolderIdAndNameMap.put(template.FolderId,template.FolderName);
				}
			}
		}

		List<RI_EmailFolderDto> emailFolderDtos = new List<RI_EmailFolderDto>();

		for(Folder folder: folderMap.values()){
			emailFolderDtos.add(new RI_EmailFolderDto(folder.Id,folder.Name));
		}

		
		for(Id folderId: emailFolderIdAndNameMap.keySet()){
			emailFolderDtos.add(new RI_EmailFolderDto(folderId,emailFolderIdAndNameMap.get(folderId)));
		}

		return emailFolderDtos;
	}

	@AuraEnabled(cacheable=true)
	public static List<EmailTemplate> getEmailTemplates(Id recordId, Id folderId) {
		List<EmailTemplate> allTemplates = [
			SELECT Id, Name, Subject, Body, TemplateType, Markup, HtmlValue
			FROM EmailTemplate
			WHERE IsActive = TRUE AND FolderId = :folderId
		];
		return allTemplates;
	}

	@AuraEnabled(cacheable=true)
	public static String getEmailTemplateAlert(Id recordId, Id templateId) {
		String recordSObjectType = recordId.getSObjectType().getDescribe().getName();

		EmailTemplate template = [
			SELECT Body, TemplateType, Markup, HtmlValue, RelatedEntityType
			FROM EmailTemplate
			WHERE Id = :templateId
		];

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
			} else if ( template.RelatedEntityType == recordSObjectType) {
				return null;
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
		return [SELECT Email FROM User WHERE Id = :UserInfo.getUserId()].Email;
	}

	@AuraEnabled(cacheable=true)
	public static List<Contact> getContactsForRecord(Id recordId) {
		String recordType = recordId.getSObjectType().getDescribe().getName();

		if (recordType == 'VRNA__Policy__c') {
			return [
				SELECT Id, Name, Email
				FROM Contact
				WHERE
					AccountId IN (
						SELECT VRNA__Account__c
						FROM VRNA__Policy__c
						WHERE Id = :recordId AND VRNA__Account__c != NULL
					)
				LIMIT 1
			];
		} else if (recordType == 'Account') {
			return [SELECT Id, Name, Email FROM Contact WHERE AccountId = :recordId];
		} else if (recordType == 'Contact') {
			return [SELECT Id, Name, Email FROM Contact WHERE Id = :recordId];
		} else if (recordType == 'VRNA__Change_Request_Endorsement__c') {
			VRNA__Change_Request_Endorsement__c policyChange = [
				SELECT VRNA__Policy__r.VRNA__Account__c
				FROM VRNA__Change_Request_Endorsement__c
				WHERE Id = :recordId AND VRNA__Policy__r.VRNA__Account__c != NULL
				LIMIT 1
			];
			if (policyChange != null) {
				return [
					SELECT Id, Name, Email
					FROM Contact
					WHERE AccountId = :policyChange.VRNA__Policy__r.VRNA__Account__c
				];
			}
		} else if (recordType == 'Task') {
			Task task = [SELECT WhatId FROM Task WHERE Id = :recordId AND WhatId != NULL LIMIT 1];
			if (task != null) {
				return getContactsForRecord(task.WhatId);
			}
		}

		return new List<Contact>();
	}

	@AuraEnabled(cacheable=true)
	public static String getEmailTemplateContent(Id templateId, Id recordId, Id contactId) {
		try {
            Messaging.SingleEmailMessage result = Messaging.renderStoredEmailTemplate(
                templateId,
                contactId,
                recordId
            );
            return result.getHtmlBody();

        } catch (Exception ex) {
            throw new AuraHandledException('Error rendering template: ' + ex.getMessage());
        }
	}

	@AuraEnabled
	public static void sendEmail(
		String toAddress,
		String fromAddress,
		String bccAddress,
		String ccAddress,
		String subject,
		String body,
		List<String> fileIds,
		String templateId,
		Id whatId,
		Id contactId
	) {
		Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();

		setFromAddress(mail, fromAddress);
		setBccAddresses(mail, bccAddress);
		setCcAddresses(mail, ccAddress);
		setSubjectAndBody(mail, subject, body, templateId);
		mail.setWhatId(whatId);
		mail.setTargetObjectId(contactId);

		if (fileIds != null && !fileIds.isEmpty()) {
			mail.setEntityAttachments(fileIds);
		}

		Messaging.sendEmail(new List<Messaging.SingleEmailMessage>{ mail });
	}

	private static void setFromAddress(Messaging.SingleEmailMessage mail, String fromAddress) {
		if (String.isNotBlank(fromAddress)) {
			if (fromAddress == 'donotreply@renegadeinsurance.com') {
				List<OrgWideEmailAddress> orgWideEmails = [
					SELECT Id
					FROM OrgWideEmailAddress
					WHERE Address = :fromAddress
					LIMIT 1
				];

				if (orgWideEmails != null && !orgWideEmails.isEmpty()) {
					mail.setOrgWideEmailAddressId(orgWideEmails[0].Id);
				}
			} else {
				mail.setReplyTo(fromAddress);
			}
		}
	}

	private static void setBccAddresses(Messaging.SingleEmailMessage mail, String bccAddress) {
		if (String.isNotBlank(bccAddress)) {
			List<String> bccList = new List<String>();
			for (String email : bccAddress.split(',')) {
				bccList.add(email.trim());
			}
			mail.setBccAddresses(bccList);
		}
	}

	private static void setCcAddresses(Messaging.SingleEmailMessage mail, String ccAddress) {
		if (String.isNotBlank(ccAddress)) {
			List<String> ccList = new List<String>();
			for (String email : ccAddress.split(',')) {
				ccList.add(email.trim());
			}
			mail.setCcAddresses(ccList);
		}
	}

	private static void setSubjectAndBody(
		Messaging.SingleEmailMessage mail,
		String subject,
		String body,
		String templateId
	) {
		if (templateId != null && !String.isEmpty(templateId)) {
			mail.setTemplateId(templateId);
		} else {
			mail.setSubject(subject);
			mail.setHtmlBody(mergeTemplate(body, subject));
		}
	}

	@AuraEnabled
	public static void removeFile(List<String> contentVersionIds) {
		try {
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
	private static String mergeTemplate(String body, String subject) {
		try {
			EmailTemplate defaultTemplate = [
				SELECT Id, HtmlValue
				FROM EmailTemplate
				WHERE DeveloperName = 'Renegade_Email_Template'
			];

			Boolean hasImages = Pattern.matches('.*<img[^>]*>.*', body);

			if (defaultTemplate != null && hasImages) {
				String htmlValueWithoutImages = body.replaceAll('<img[^>]*>', '');
				return defaultTemplate.HtmlValue.replace('body-here', htmlValueWithoutImages)
					.replace('subject-here', subject);
			}

			return body;
		} catch (Exception e) {
			throw new AuraHandledException(e.getMessage());
		}
	}
}
