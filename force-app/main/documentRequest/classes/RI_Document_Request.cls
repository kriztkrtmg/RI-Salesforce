/**
 * @description Main class for handling document request operations including creation, updates, and email notifications.
 * Manages document request processing, callouts to external services, and email communications.
 * @author            : Nabin Shrestha
 * @group             : Document Request
 * @last modified on  : 06-08-2025
 * @last modified by  : Arijeet
**/
@SuppressWarnings(
	'PMD.CognitiveComplexity, PMD.NcssMethodCount, PMD.AvoidDeeplyNestedIfStmts, PMD.ExcessiveParameterList'
)
public with sharing class RI_Document_Request {
	private List<Document_Request__c> newList;
	private Map<Id, Document_Request__c> oldMap;
	private final String otherDocumentType = 'OTHER';
	private final String anyDocumentType = 'ANY';
	private final String parentType = 'OPPORTUNITY';

	/**
	 * @description Constructor for the document request handler
	 * @param newList List of new document request records
	 * @param oldMap Map of old document request records
	 */
	public RI_Document_Request(List<Document_Request__c> newList, Map<Id, Document_Request__c> oldMap) {
		this.newList = newList;
		this.oldMap = oldMap;
	}

	/**
	 * @description Main execution method that handles different trigger contexts
	 */
	public void execute() {
		if (Trigger.isAfter && Trigger.isInsert) {
			createCalloutToGenerateShortLink();
		}
		if (Trigger.isAfter && Trigger.isUpdate) {
			validateAndSendClientEmail();
		}
		if (Trigger.isBefore) {
			updateDocumentTypesForEmailTemplate();
		}
	}

	/**
	 * @description Creates document types for the payload
	 * @param productType The type of product
	 * @param documents List of documents to include
	 * @return RI_DocumentRequestPayload.DocumentTypes The created document types object
	 */
	private RI_DocumentRequestPayload.DocumentTypes getDocumentTypesForPayload(
		String productType,
		List<RI_DocumentRequestPayload.Documents> documents
	) {
		RI_DocumentRequestPayload.DocumentTypes documentTypes = new RI_DocumentRequestPayload.DocumentTypes();
		documentTypes.productType = productType;
		documentTypes.documents = documents;
		return documentTypes;
	}

	/**
	 * @description Creates a documents object for the payload
	 * @param type The type of document
	 * @param values List of values for the document
	 * @return RI_DocumentRequestPayload.Documents The created documents object
	 */
	private RI_DocumentRequestPayload.Documents getDocuments(
		String type,
		List<RI_DocumentRequestPayload.Values> values
	) {
		RI_DocumentRequestPayload.Documents documents = new RI_DocumentRequestPayload.Documents();
		documents.type = type;
		documents.values = values;
		return documents;
	}

	/**
	 * @description Creates a values object for the payload
	 * @param label The display label
	 * @param code The code identifier
	 * @param genCode The generation code
	 * @param description The description text
	 * @return RI_DocumentRequestPayload.Values The created values object
	 */
	private RI_DocumentRequestPayload.Values getValues(String label, String code, String genCode, String description) {
		RI_DocumentRequestPayload.Values values = new RI_DocumentRequestPayload.Values();
		values.label = label;
		values.code = code;
		values.genCode = genCode;
		values.description = description;
		return values;
	}

	/**
	 * @description Creates an agent object for the document request payload
	 * @param user The user record to create agent from
	 * @return RI_DocumentRequestPayload.Agent The created agent object
	 */
	private RI_DocumentRequestPayload.Agent getAgent(User user) {
		RI_DocumentRequestPayload.Agent agent = new RI_DocumentRequestPayload.Agent();
		agent.firstName = user.FirstName;
		agent.lastName = user.LastName;
		agent.email = user.Email;
		agent.phoneNumber = user.Phone;
		agent.avatar = String.isNotBlank(user.MediumPhotoUrl) ? user.MediumPhotoUrl : '';
		return agent;
	}

	/**
	 * @description Creates a contact object for the document request payload
	 * @param sourceAccount The account record to create contact from
	 * @return RI_DocumentRequestPayload.Contact The created contact object
	 */
	private RI_DocumentRequestPayload.Contact getContact(Account sourceAccount) {
		RI_DocumentRequestPayload.Contact contact = new RI_DocumentRequestPayload.Contact();
		contact.firstName = sourceAccount.VRNA__First_Name__c;
		contact.lastName = sourceAccount.VRNA__Last_Name__c;
		contact.email = sourceAccount.VRNA__Email__c;
		contact.phoneNumber = sourceAccount.Phone;
		return contact;
	}

	/**
	 * @description Gets list of values for any document type
	 * @param docRequest The document request record
	 * @return List<RI_DocumentRequestPayload.Values> List of values for any document type
	 */
	private List<RI_DocumentRequestPayload.Values> getListOfValuesForAnyType(Document_Request__c docRequest) {
		List<RI_DocumentRequestPayload.Values> listOfValuesForAnyType = new List<RI_DocumentRequestPayload.Values>();
		if (String.isBlank(docRequest.Document_Types__c)) {
			return listOfValuesForAnyType;
		}

		List<String> splittedDocTypes = new List<String>();
		String docTypes = docRequest.Document_Types__c;

		if (docTypes.contains(';')) {
			splittedDocTypes = docTypes.split(';');
		} else {
			splittedDocTypes.add(docTypes);
		}

		Map<String, RI_DocumentMapperController.DocumentMapperDTO> documentMappings = RI_DocumentMapperController.getDocumentMappings(
			splittedDocTypes
		);

		for (String docType : splittedDocTypes) {
			if (documentMappings != null && documentMappings.containsKey(docType)) {
				RI_DocumentRequestPayload.Values valuesForAnyType = getValues(
					docType,
					docType.toUpperCase().replace(' ', '_'),
					documentMappings.get(docType).gencode,
					documentMappings.get(docType).description
				);
				listOfValuesForAnyType.add(valuesForAnyType);
			}
		}

		return listOfValuesForAnyType;
	}

	/**
	 * @description Gets list of values for other document type
	 * @param docRequest The document request record
	 * @return List<RI_DocumentRequestPayload.Values> List of values for other document type
	 */
	private List<RI_DocumentRequestPayload.Values> getListOfValuesForOtherType(Document_Request__c docRequest) {
		List<RI_DocumentRequestPayload.Values> listOfValuesForOtherType = new List<RI_DocumentRequestPayload.Values>();

		if (String.isBlank(docRequest.Other_Documents__c)) {
			return listOfValuesForOtherType;
		}

		List<String> splitedOtherDocuments = new List<String>();

		String otherDocuments = docRequest.Other_Documents__c;

		if (otherDocuments.contains(',')) {
			splitedOtherDocuments = otherDocuments.split(',');
		} else {
			splitedOtherDocuments.add(otherDocuments);
		}

		for (String docType : splitedOtherDocuments) {
			RI_DocumentRequestPayload.Values valuesForOtherType = getValues(
				docType,
				docType.trim().toUpperCase().replace(' ', '_'),
				'OTH',
				null
			);
			listOfValuesForOtherType.add(valuesForOtherType);
		}

		return listOfValuesForOtherType;
	}

	/**
	 * @description Creates callout request to generate short link
	 */
	private void createCalloutToGenerateShortLink() {
		Map<Id, RI_DocumentRequestPayload> formRequests = new Map<Id, RI_DocumentRequestPayload>();
		List<Document_Request__c> docRequestRecords = new List<Document_Request__c>();

		List<Id> userIds = new List<Id>();
		List<Id> policyIds = new List<Id>();
		List<Id> accountIds = new List<Id>();

		for (Document_Request__c docRequest : newList) {
			if (
				(String.isNotBlank(docRequest.Document_Types__c) || String.isNotBlank(docRequest.Other_Documents__c)) &&
				docRequest.Policy__c != null
			) {
				docRequestRecords.add(docRequest);
				userIds.add(docRequest.OwnerId);
				policyIds.add(docRequest.Policy__c);
			}
		}

		Map<Id, User> userByUserIds = new Map<Id, User>(RI_UserSelector.getUsersByIds(userIds));

		if (userByUserIds.isEmpty() || policyIds.isEmpty()) {
			return;
		}

		List<VRNA__Policy__c> documentAssociatedPolicies = getAssociatedPolicies(policyIds);

		for (VRNA__Policy__c policy : documentAssociatedPolicies) {
			accountIds.add(policy.VRNA__Account__c);
		}

		List<Account> documentAssociatedAccounts = RI_AccountSelector.getAccountsByAccountIds(accountIds);

		Map<Id, VRNA__Policy__c> policyMap = new Map<Id, VRNA__Policy__c>(documentAssociatedPolicies);
		Map<Id, Account> accountsMap = new Map<Id, Account>(documentAssociatedAccounts);

		for (Document_Request__c docRequest : docRequestRecords) {
			if (userByUserIds.containsKey(docRequest.OwnerId)) {
				VRNA__Policy__c associatedPolicy = policyMap.get(docRequest.Policy__c);
				formRequests.put(
					docRequest.Id,
					buildRequestPayloadForCallout(
						docRequest,
						userByUserIds.get(docRequest.OwnerId),
						accountsMap.get(associatedPolicy.VRNA__Account__c)
					)
				);
			}
		}

		if (formRequests.isEmpty()) {
			return;
		}

		if (!Test.isRunningTest()) {
			System.enqueueJob(new RI_DocumentRequestQueueable(formRequests));
		}
	}

	/**
	 * @description Builds document request payload for callout
	 * @param docRequest The document request record
	 * @param user The user record
	 * @param associatedAccount The associated account record
	 * @return RI_DocumentRequestPayload The built request payload
	 */
	private RI_DocumentRequestPayload buildRequestPayloadForCallout(
		Document_Request__c docRequest,
		User user,
		Account associatedAccount
	) {
		List<RI_DocumentRequestPayload.Documents> listOfDocuments = new List<RI_DocumentRequestPayload.Documents>();
		List<RI_DocumentRequestPayload.DocumentTypes> listOfDocumentTypes = new List<RI_DocumentRequestPayload.DocumentTypes>();
		List<RI_DocumentRequestPayload.Values> listOfValuesForOtherType = new List<RI_DocumentRequestPayload.Values>();
		List<RI_DocumentRequestPayload.Values> listOfValuesForAnyType = new List<RI_DocumentRequestPayload.Values>();

		RI_DocumentRequestPayload.Agent agent = getAgent(user);
		RI_DocumentRequestPayload.Contact contact = getContact(associatedAccount);

		if (String.isNotBlank(docRequest.Document_Types__c)) {
			listOfValuesForAnyType = getListOfValuesForAnyType(docRequest);
			if (!listOfValuesForAnyType.isEmpty()) {
				RI_DocumentRequestPayload.Documents documents = getDocuments(anyDocumentType, listOfValuesForAnyType);
				listOfDocuments.add(documents);
			}
		}

		if (String.isNotBlank(docRequest.Other_Documents__c)) {
			listOfValuesForOtherType = getListOfValuesForOtherType(docRequest);
			if (!listOfValuesForOtherType.isEmpty()) {
				RI_DocumentRequestPayload.Documents documents = getDocuments(
					otherDocumentType,
					listOfValuesForOtherType
				);
				listOfDocuments.add(documents);
			}
		}

		listOfDocumentTypes.add(getDocumentTypesForPayload(docRequest.Product_Type__c.toUpperCase(), listOfDocuments));

		RI_DocumentRequestPayload docRequestWrapper = new RI_DocumentRequestPayload();
		docRequestWrapper.type = docRequest.Type__c.toUpperCase();
		docRequestWrapper.agent = agent;
		docRequestWrapper.documentTypes = listOfDocumentTypes;
		docRequestWrapper.contact = contact;
		docRequestWrapper.parentId = docRequest.Policy__c;
		docRequestWrapper.parentType = parentType;
		docRequestWrapper.documentRequestId = docRequest.Id;
		return docRequestWrapper;
	}

	/**
	 * @description Sends email for document request
	 * @param policyIdVsAccount Map of policy IDs to accounts
	 * @param accountToContactMap Map of account IDs to contact IDs
	 * @param updatedDocReqRecords List of updated document request records
	 */
	private void sendEmailForDocumentRequest(
		Map<Id, Account> policyIdVsAccount,
		Map<Id, Id> accountToContactMap,
		List<Document_Request__c> updatedDocReqRecords
	) {
		try {
			Logger.info('sendEmailForDocumentRequest');
			List<Messaging.SingleEmailMessage> emailList = new List<Messaging.SingleEmailMessage>();
			
			if (!EmailTemplate.SObjectType.getDescribe().isAccessible()) {
				Logger.error('No access to EmailTemplate object');
				Logger.saveLog();
				return;
			}
			
			EmailTemplate template = [
				SELECT Id, Subject, Description, HtmlValue, DeveloperName, Body
				FROM EmailTemplate
				WHERE DeveloperName = 'Document_Outreach_Request'
				LIMIT 1
			];

			if (policyIdVsAccount.isEmpty() || updatedDocReqRecords.isEmpty()) {
				return;
			}
			for (Document_Request__c docrequest : updatedDocReqRecords) {
				Account recipientAccount = policyIdVsAccount.get(docrequest.Policy__c);

				Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
				email.setToAddresses(new List<String>{ policyIdVsAccount.get(docrequest.Policy__c).VRNA__Email__c });
				email.setTreatTargetObjectAsRecipient(false);
				email.setTargetObjectId(accountToContactMap.get(recipientAccount.Id));
				email.setTemplateId(template.id);
				email.setwhatId(docrequest.id);
				emailList.add(email);
			}
			if (!emailList.isEmpty()) {
				Messaging.sendEmail(emailList);
			}

			Logger.saveLog();
		} catch (Exception ex) {
			Logger.error(ex.getMessage(), ex);
			Logger.saveLog();
		}
	}

	/**
	 * @description Validates fields and sends email containing short URL to client
	 */
	private void validateAndSendClientEmail() {
		List<Id> policyIds = new List<Id>();
		List<Document_Request__c> updatedDocReqRecords = new List<Document_Request__c>();

		for (Document_Request__c docRequest : newList) {
			if (
				!oldMap.isEmpty() &&
				oldMap.get(docRequest.Id).Status__c != docRequest.Status__c &&
				docRequest.Status__c == 'Sent' &&
				String.isNotBlank(docRequest.Policy__c) &&
				String.isNotBlank(docRequest.Document_Request_Link__c)
			) {
				policyIds.add(docRequest.Policy__c);
				updatedDocReqRecords.add(docRequest);
			}
		}

		if (policyIds.isEmpty()) {
			return;
		}

		List<Id> accountIds = new List<Id>();
		List<VRNA__Policy__c> associatedPolicies = getAssociatedPolicies(policyIds);
		for (VRNA__Policy__c policy : associatedPolicies) {
			if (String.isNotBlank(policy.VRNA__Account__c)) {
				accountIds.add(policy.VRNA__Account__c);
			}
		}

		if (accountIds.isEmpty()) {
			return;
		}

		List<Account> associatedAccounts = RI_AccountSelector.getAccountsByAccountIds(accountIds);
		Map<Id, Account> accountsMap = new Map<Id, Account>(associatedAccounts);
		Map<Id, Account> policyIdVsAccount = new Map<Id, Account>();

		List<Contact> contacts = RI_ContactSelector.getContactsByAccountIds(accountIds);
		Map<Id, Id> accountToContactMap = new Map<Id, Id>();

		for (Account acc : associatedAccounts) {
			if (String.isBlank(acc.VRNA__Email__c)) {
				Logger.error('Email not found in account ' + acc.Id);
				Logger.saveLog();
				continue;
			}

			for (Contact con : contacts) {
				accountToContactMap.put(acc.Id, con.Id);
				break;
			}
		}

		for (VRNA__Policy__c policy : associatedPolicies) {
			policyIdVsAccount.put(policy.Id, accountsMap.get(policy.VRNA__Account__c));
		}
		if (!policyIdVsAccount.isEmpty() && !updatedDocReqRecords.isEmpty()) {
			sendEmailForDocumentRequest(policyIdVsAccount, accountToContactMap, updatedDocReqRecords);
		}
	}

	/**
	 * @description Gets policies with account IDs
	 * @param policyIds List of policy IDs to query
	 * @return List<VRNA__Policy__c> List of policies with account IDs
	 */
	private List<VRNA__Policy__c> getAssociatedPolicies(List<Id> policyIds) {
		if (!VRNA__Policy__c.SObjectType.getDescribe().isAccessible()) {
			return new List<VRNA__Policy__c>();
		}
		List<VRNA__Policy__c> policies = [
			SELECT Id, VRNA__Account__c
			FROM VRNA__Policy__c
			WHERE Id IN :policyIds AND VRNA__Account__c != NULL
		];
		return policies;
	}

	/**
	 * @description Updates Document_Types_for_Email_Template__c field based on Document_Types__c and Other_Documents__c
	 */
	private void updateDocumentTypesForEmailTemplate() {
		for (Document_Request__c docReq : newList) {
			Boolean isOldMapPresent = oldMap != null;
			Document_Request__c oldDocReq = isOldMapPresent ? oldMap.get(docReq.Id) : null;

			Boolean needsUpdate =
				(isOldMapPresent &&
				(docReq.Document_Types__c != oldDocReq.Document_Types__c ||
				docReq.Other_Documents__c != oldDocReq.Other_Documents__c)) ||
				(!isOldMapPresent &&
				(String.isNotBlank(docReq.Document_Types__c) || String.isNotBlank(docReq.Other_Documents__c)));

			if (needsUpdate) {
				updateDocTypeField(docReq);
			}
		}
	}

	/**
	 * @description Updates individual field when related fields are changed
	 * @param docReq The document request record to update
	 */
	private void updateDocTypeField(Document_Request__c docReq) {
		List<String> splittedDocTypes = new List<String>();
		List<String> splitedOtherDocuments = new List<String>();
		String docTypeHtml = '';
		Integer index = 1;

		if (String.isNotBlank(docReq.Document_Types__c)) {
			if (docReq.Document_Types__c.contains(';')) {
				splittedDocTypes = docReq.Document_Types__c.split(';');
			} else {
				splittedDocTypes.add(docReq.Document_Types__c);
			}
		}
		if (String.isNotBlank(docReq.Other_Documents__c)) {
			if (docReq.Other_Documents__c.contains(',')) {
				splitedOtherDocuments = docReq.Other_Documents__c.split(',');
			} else {
				splitedOtherDocuments.add(docReq.Other_Documents__c);
			}
		}
		splittedDocTypes.addAll(splitedOtherDocuments);

		for (String docType : splittedDocTypes) {
			docTypeHtml = docTypeHtml + String.valueOf(index++) + '. ' + docType + '<br/>';
		}
		docReq.Document_Types_for_Email_Template__c = docTypeHtml;
	}
}
