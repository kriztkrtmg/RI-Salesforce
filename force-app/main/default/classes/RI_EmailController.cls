/**
 * @description       : Controller for email-related functionality, including folder management, 
 * 						template retrieval, and email sending.
 * @author            : Binod Mishra
 * @group             : Email Management
 * @last modified on  : 06-11-2025
 * @last modified by  : Arijeet
**/
@SuppressWarnings('PMD.CognitiveComplexity, PMD.ExcessiveParameterList')
public with sharing class RI_EmailController {
	
	/**
	 * @description : Fetches email folders accessible to the current user.
	 * @return List<RI_EmailFolderDto> - List of email folders with Id and Name.
	 */
	@AuraEnabled(cacheable=true)
	public static List<RI_EmailFolderDto> getEmailFolders() {
		if( !EmailTemplate.SObjectType.getDescribe().isAccessible() 
		|| !UserRecordAccess.SObjectType.getDescribe().isAccessible()
		){
			throw new AuraHandledException('You do not have access to EmailTemplate or UserRecordAccess records');
		}

		Id userId = UserInfo.getUserId();

		List<EmailTemplate> allEmailTemplates = 
		[
			SELECT FolderId, FolderName 
			FROM EmailTemplate
			WHERE IsActive = true
			ORDER BY FolderName
		];

		Map<Id,String> folderIdAndNameMap = new Map<Id,String>();
		for(EmailTemplate template: allEmailTemplates){
			if(!folderIdAndNameMap.containsKey(template.FolderId)){
				folderIdAndNameMap.put(template.FolderId,template.FolderName);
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
				emailFolderDtos.add(new RI_EmailFolderDto(folderId,folderIdAndNameMap.get(folderId)));	
			}
		}

		emailFolderDtos.sort();
		return emailFolderDtos;
	}

	/**
	 * @description : Fetches email templates for a given folder.
	 * @param recordId The Id of the record (e.g., Policy) to fetch templates for.
	 * @param folderId The Id of the folder to fetch templates from.
	 * @return List<EmailTemplate> - List of email templates.
	 */
	@AuraEnabled(cacheable=true)
	public static List<EmailTemplate> getEmailTemplates(Id recordId, Id folderId) {
		if( !EmailTemplate.SObjectType.getDescribe().isAccessible() ){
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
	 * @description : Checks if an email template is supported for a given record.
	 * @param recordId The Id of the record (e.g., Policy) to check template support for.
	 * @param templateId The Id of the email template to check.
	 * @return String - Error message if the template is not supported, null otherwise.
	 */
	@AuraEnabled(cacheable=true)
	public static String getEmailTemplateAlert(Id recordId, Id templateId) {
		String recordSObjectType = recordId.getSObjectType().getDescribe().getName();

		if( !EmailTemplate.SObjectType.getDescribe().isAccessible()){
			throw new AuraHandledException('You do not have access to EmailTemplate records');
		}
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

	/**
	 * @description : Fetches the email address of the current user.
	 * @return String - The email address of the current user.
	 */
	@AuraEnabled(cacheable=true)
	public static String getCurrentUserEmail() {
		return [SELECT Email FROM User WHERE Id = :UserInfo.getUserId()].Email;
	}

	/**
	 * @description : Fetches contacts associated with a given record.
	 * @param recordId The Id of the record (e.g., Policy) to fetch contacts for.
	 * @return List<Contact> - List of contacts associated with the record.
	 */
	@AuraEnabled(cacheable=true)
	public static List<Contact> getContactsForRecord(Id recordId) {
		if (recordId == null) {
			return new List<Contact>();
		}
		if( !Contact.SObjectType.getDescribe().isAccessible() 
		|| !Account.SObjectType.getDescribe().isAccessible() 
		|| !VRNA__Policy__c.SObjectType.getDescribe().isAccessible()
		|| !VRNA__Change_Request_Endorsement__c.SObjectType.getDescribe().isAccessible()
		|| !Task.SObjectType.getDescribe().isAccessible()
		){
			throw new AuraHandledException('You do not have access to Contact, Account, Change Request Endorsement or Task records');
		}

		String recordType = recordId.getSObjectType().getDescribe().getName();

		if (recordType == 'VRNA__Policy__c') {
			return [
				SELECT Id, Name, Email
				FROM Contact
				WHERE
				Email != null
				AND	AccountId IN (
						SELECT VRNA__Account__c
						FROM VRNA__Policy__c
						WHERE Id = :recordId AND VRNA__Account__c != NULL
					)
			];
		} else if (recordType == 'Account') {
			return [SELECT Id, Name, Email FROM Contact WHERE AccountId = :recordId AND Email != null];
		} else if (recordType == 'Contact') {
			return [SELECT Id, Name, Email FROM Contact WHERE Id = :recordId AND Email != null];
		} else if (recordType == 'VRNA__Change_Request_Endorsement__c') {
			VRNA__Change_Request_Endorsement__c policyChange = [
				SELECT VRNA__Policy__r.VRNA__Account__c
				FROM VRNA__Change_Request_Endorsement__c
				WHERE Id = :recordId AND VRNA__Policy__r.VRNA__Account__c != NULL
			];
			if (policyChange != null) {
				return [
					SELECT Id, Name, Email
					FROM Contact
					WHERE AccountId = :policyChange.VRNA__Policy__r.VRNA__Account__c AND Email != null
				];
			}
		} else if (recordType == 'Task') {
			Task task = [SELECT WhatId FROM Task WHERE Id = :recordId AND WhatId != NULL];
			if (task != null) {
				return getContactsForRecord(task.WhatId);
			}
		}

		return new List<Contact>();
	}

	/**
	 * @description : Fetches mortgage contacts.
	 * @return List<Contact> - List of mortgage contacts.
	 */
	@AuraEnabled
	public static List<Contact> getMortgageContacts() {
			return [
				SELECT Id, Name, Email
				FROM Contact
				WHERE
				Email != null
				AND Account.VRNA__Vendor_Type__c = 'Mortgage Company'
				ORDER BY Name
			];
		}

	/**
	 * @description : Fetches the content of an email template.
	 * @param templateId The Id of the email template to fetch content for.
	 * @param recordId The Id of the record (e.g., Policy) to fetch template content for.
	 * @param contactId The Id of the contact to fetch template content for.
	 * @return String - The content of the email template.
	 */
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

	/**
	 * @description : Sends an email.
	 * @param toAddress The email address of the recipient.
	 * @param fromAddress The email address of the sender.
	 * @param bccAddress The email address of the BCC recipient.
	 * @param ccAddress The email address of the CC recipient.
	 * @param subject The subject of the email.
	 * @param body The body of the email.
	 * @param fileIds The list of fileIds to attach to the email.
	 * @param templateId The Id of the email template to use.
	 * @param whatId The Id of the record (e.g., Policy) to send the email from.
	 * @param contactId The Id of the contact to send the email to.
	 */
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

	/**
	 * @description : Sends an email with attachments.
	 * @param toAddress The email address of the recipient.
	 * @param fromAddress The email address of the sender.
	 * @param bccAddress The email address of the BCC recipient.
	 * @param ccAddress The email address of the CC recipient.
	 * @param subject The subject of the email.
	 * @param body The body of the email.
	 * @param templateId The Id of the email template to use.
	 * @param whatId The Id of the record (e.g., Policy) to send the email from.
	 * @param contactId The Id of the contact to send the email to.
	 * @param replyTo The email address of the reply-to recipient.
	 * @param base64Files The list of base64-encoded files to attach to the email.
	 */
	@AuraEnabled
	public static void sendEmailWithFiles(
		String toAddress,
		String fromAddress,
		String bccAddress,
		String ccAddress,
		String subject,
		String body,
		String templateId,
		Id whatId,
		Id contactId,
		String replyTo,
		List<Map<String, Object>> base64Files
	) {
		Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();

		setFromAddress(mail, fromAddress);
		setBccAddresses(mail, bccAddress);
		setCcAddresses(mail, ccAddress);
		setSubjectAndBody(mail, subject, body, templateId);
		mail.setWhatId(whatId);
		mail.setTargetObjectId(contactId);
		if (replyTo != null && replyTo != '') {
			mail.setReplyTo(replyTo);
		}
		setFileAttachmentFromVdocs(mail, base64Files);

		Messaging.sendEmail(new List<Messaging.SingleEmailMessage>{ mail });
	}

	private static void setFromAddress(Messaging.SingleEmailMessage mail, String fromAddress) {
		if( !OrgWideEmailAddress.SObjectType.getDescribe().isAccessible()){
			throw new AuraHandledException('You do not have access to OrgWideEmailAddress records');
		}
		if (String.isNotBlank(fromAddress)) {
			Set<String> orgWideEmailAddresses = new Set<String>{
				'donotreply@renegadeinsurance.com',
				'renewals@renegadeinsurance.com',
				'plchanges@renegadeinsurance.com'
			};
			if (orgWideEmailAddresses.contains(fromAddress)) {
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

	private static void setFileAttachmentFromVdocs(
		Messaging.SingleEmailMessage mail,
		List<Map<String, Object>> base64Files
	) {
		if (base64Files != null && !base64Files.isEmpty()) {
			List<Messaging.Emailfileattachment> attachments = new List<Messaging.Emailfileattachment>();

			for (Map<String, Object> fileData : base64Files) {
				if (
					fileData.containsKey('base64String') &&
					fileData.containsKey('fileName') &&
					fileData.get('base64String') != null &&
					fileData.get('fileName') != null
				) {
					String base64String = (String) fileData.get('base64String');
					String fileName = (String) fileData.get('fileName');

					// Decode the Base64 string to Blob
					Blob fileBlob = EncodingUtil.base64Decode(base64String);

					Messaging.Emailfileattachment attachment = new Messaging.Emailfileattachment();
					attachment.setBody(fileBlob);
					attachment.setFileName(fileName);
					attachments.add(attachment);
				}
			}

			if (!attachments.isEmpty()) {
				mail.setFileAttachments(attachments);
			}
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

	/**
	 * @description : Removes files from the ContentDocument object.
	 * @param contentVersionIds The list of ContentVersionIds to remove.
	 */
	@AuraEnabled
	public static void removeFile(List<String> contentVersionIds) {		
		try {
			if( !ContentDocument.SObjectType.getDescribe().isAccessible() 
				|| !ContentDocument.SObjectType.getDescribe().isDeletable()
				|| !ContentVersion.SObjectType.getDescribe().isAccessible()
			){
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

	/**
	 * @description : Fetches recent EmailMessage records linked to the given record (e.g., Policy) via RelatedToId.
	 *                Returns the 10 most recent emails, ordered by MessageDate descending.
	 *                Used for displaying a timeline of recent emails in the LWC.
	 * @param recordId The Id of the record (e.g., Policy) to fetch emails for.
	 * @return List<EmailMessage> - List of recent EmailMessage records.
	 * @throws AuraHandledException if the user does not have access to EmailMessage records.
	 */

	@AuraEnabled(cacheable=true)
	public static List<EmailMessage> getRecentEmailsForRecord(Id recordId) {
		if (recordId == null) {
			return new List<EmailMessage>();
		}
		if( !EmailMessage.SObjectType.getDescribe().isAccessible()){
			throw new AuraHandledException('You do not have access to EmailMessage records');
		}
		// You can add more fields as needed
		return [
			SELECT Id, Subject, FromAddress, ToAddress, CcAddress, BccAddress, MessageDate, Status, TextBody, HtmlBody, CreatedBy.Name
			FROM EmailMessage
			WHERE RelatedToId = :recordId
			ORDER BY MessageDate DESC
			LIMIT 5
		];
	}
}
