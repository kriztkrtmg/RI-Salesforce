/**
 * @description       : Service class for handling document upload operations
 * @author            : Binod
 * @group             :
 * @last modified on  : 12-18-2024
 **/
@SuppressWarnings('PMD.CognitiveComplexity,  PMD.ExcessiveParameterList')
public with sharing class RI_InboundDocumentUploadService {
	/**
	 * Creates an upload request for the document.
	 */
	public static RI_VDocUploadFileRequest createUploadRequest(
		Schema.SObjectType sObjectType,
		Id parentId,
		RI_IncomingDocumentUploadRequest requestBody,
		String notes
	) {
		Map<String, String> documentTypeMap = null;
		if (!Test.isRunningTest()) {
			documentTypeMap = RI_VDocAPIService.getGenCode().codes;
		}
		String documentType = documentTypeMap != null && documentTypeMap.containsKey(requestBody.documentTypeCode)
			? requestBody.documentTypeCode
			: 'OTH';

		String documentTypeDesc = requestBody.documentTypeLabel;
		User currentUser = [SELECT Id, FirstName, LastName FROM User WHERE Id = :UserInfo.getUserId() LIMIT 1];

		if (String.isBlank(documentTypeDesc) && documentTypeMap != null && documentTypeMap.containsKey(documentType)) {
			documentTypeDesc = documentTypeMap.get(documentType);
		}

		if (sObjectType.equals(Account.SObjectType)) {
			return createAccountUploadRequest(
				parentId,
				requestBody,
				notes,
				documentType,
				currentUser,
				documentTypeDesc
			);
		} else if (sObjectType.equals(VRNA__Policy__c.SObjectType)) {
			return createPolicyUploadRequest(parentId, requestBody, notes, documentType, currentUser, documentTypeDesc);
		} else if (sObjectType.equals(VRNA__Claims__c.SObjectType)) {
			return createClaimUploadRequest(parentId, requestBody, notes, documentType, currentUser, documentTypeDesc);
		} else if (sObjectType.equals(Task.SObjectType)) {
			return createTaskUploadRequest(parentId, requestBody, notes, documentType, currentUser, documentTypeDesc);
		} else if (sObjectType.equals(Proposed_Carrier__c.SObjectType)) {
			return createProposedCarrierUploadRequest( parentId,requestBody,notes,documentType,currentUser, documentTypeDesc);
		} else if (sObjectType.equals(Agency__c.SObjectType)){
			return createAgencyUploadRequest(parentId, requestBody, notes, documentType, currentUser, documentTypeDesc);
		}


		return null;
	}

	private static RI_VDocUploadFileRequest createAccountUploadRequest(
		Id parentId,
		RI_IncomingDocumentUploadRequest requestBody,
		String notes,
		String documentType,
		User user,
		String documentTypeDesc
	) {
		Account account = RI_AccountHelper.getAccountByAccountId(parentId);
		if (account != null) {
			String finalNotes = String.isNotBlank(notes)
				? notes
				: 'Document Name: ' + requestBody.attachmentLabel + ' for account: ' + account.Name;

			return new RI_VDocUploadFileRequest(
				parentId, // accountId
				account.Name, // accountName
				user.Id, // userId
				user.FirstName + ' ' + user.LastName, // addWho
				requestBody.attachmentType, // fileType
				null, // fileTypeDesc
				account.Name + '-' + documentTypeDesc, // fileDesc
				documentType, // fileCode
				requestBody.attachmentLabel, // fileName
				requestBody.attachmentBlob, // file
				null, // policyId
				null, // policyName
				null, // claimId
				null, // contactId
				null, // agencyId
				null, // taskId
				null, // docOutreachId
				null, // proposedCarrierId
				finalNotes, // notes
				'Policy', // cabinetId
				null // keywords
			);
		} else {
			setErrorResponse('Account not found with ID: ' + parentId);
			return null;
		}
	}

	private static RI_VDocUploadFileRequest createPolicyUploadRequest(
		Id parentId,
		RI_IncomingDocumentUploadRequest requestBody,
		String notes,
		String documentType,
		User user,
		String documentTypeDesc
	) {
		List<VRNA__Policy__c> policies = RI_PolicySelector.getPolicyById(parentId);
		if (policies != null && !policies.isEmpty()) {
			VRNA__Policy__c policy = policies[0];
			Account account = RI_AccountHelper.getAccountByAccountId(policy.VRNA__Account__c);
			if (account != null) {
				String finalNotes = String.isNotBlank(notes)
					? notes
					: 'Document Name: ' + requestBody.attachmentLabel + ' for policy: ' + policy.Name;
				String effectiveDate = '';
				if (policy.VRNA__Effective_Date__c != null) {
					effectiveDate = '-'+ RI_Utils.convertDateAndTimeToDate(
						(DateTime) policy.VRNA__Effective_Date__c,
						'MMM dd yyyy'
					);
				}
				return new RI_VDocUploadFileRequest(
					account.Id,                   // accountId
					account.Name,               // accountName
					user.Id,                    // userId
					user.FirstName + ' ' + user.LastName, // addWho
					requestBody.attachmentType, // fileType
					null,                       // fileTypeDesc
					account.Name + '-' + documentTypeDesc, // fileDesc
					documentType,               // fileCode
					requestBody.attachmentLabel, // fileName
					requestBody.attachmentBlob, // file
					policy.Id,                       // policyId
					policy.Name,                       // policyName
					null,                       // claimId
					null,                       // contactId
					null,                       // agencyId
					null,                       // taskId
					null,                       // docOutreachId
					null,                       // proposedCarrierId
					finalNotes,                 // notes
					'Policy',                   // cabinetId
					null                        // keywords
				);
			} else {
				setErrorResponse('Account not found for policy with ID: ' + parentId);
				return null;
			}
		} else {
			setErrorResponse('Policy not found with ID: ' + parentId);
			return null;
		}
	}

	private static RI_VDocUploadFileRequest createClaimUploadRequest(
		Id parentId,
		RI_IncomingDocumentUploadRequest requestBody,
		String notes,
		String documentType,
		User user,
		String documentTypeDesc
	) {

		List<VRNA__Claims__c> claims = RI_ClaimSelector.getClaimById(parentId);
		if (claims != null && !claims.isEmpty()) {
			VRNA__Claims__c claim = claims[0];
		
			List<VRNA__Policy__c> policies = RI_PolicySelector.getPolicyById(claim.VRNA__Policy__c);
			if (policies != null && !policies.isEmpty()) {
				VRNA__Policy__c policy = policies[0];
				String effectiveDate = '';
				if (policy.VRNA__Effective_Date__c != null) {
					effectiveDate = '-'+ RI_Utils.convertDateAndTimeToDate(
							(DateTime) policy.VRNA__Effective_Date__c,
							'MMM dd yyyy'
						);
				}
				
				Account account = RI_AccountHelper.getAccountByAccountId(policy.VRNA__Account__c);
				if (account != null) {
					
					String finalNotes = String.isNotBlank(notes)
						? notes
						: 'Document Name: ' + requestBody.attachmentLabel + ' for Claim: ' + claim.Name;
					}
					/*
					RI_VDocUploadFileRequest(
						String accountId,
						String accountName,
						String userId,
						String addWho,
						String fileType,
						String fileTypeDesc,
						String fileDesc,
						String fileCode,
						String fileName,
						String file,
						String policyId,
						String policyName,
						String claimId,
						String contactId,
						String agencyId,
						String taskId,
						String docOutreachId,
						String proposedCarrierId,
						String notes,
						String cabinetId,
						String keywords)
					*/
					return new RI_VDocUploadFileRequest(
						account.Id,                 // accountId
						account.Name,               // accountName
						user.Id,                    // userId
						user.FirstName + ' ' + user.LastName, // addWho
						requestBody.attachmentType, // fileType
						null,                       // fileTypeDesc
						policy.VRNA__Policy_Type__c + '-' + documentTypeDesc + effectiveDate, // fileDesc
						documentType,               // fileCode
						requestBody.attachmentLabel, // fileName
						requestBody.attachmentBlob, // file
						policy.Id,                  // policyId
						policy.Name,                // policyName
						claim.Id,                   // claimId
						null,                       // contactId
						null,                       // agencyId
						null,                       // taskId
						requestBody.documentRequestId, // docOutreachId
						null,                       // proposedCarrierId
						finalNotes,                 // notes
						'Policy',                   // cabinetId
						null                        // keywords
					);

				} else {
					setErrorResponse('Account not found for policy with ID: ' + policy.Id);
					return null;
				}
			} else {
				setErrorResponse('Policy not found with ID: ' + parentId);
				return null;
			}
		} else {
				setErrorResponse('Claim not found with ID: ' + parentId);
				return null;
			}
	}

	private static RI_VDocUploadFileRequest createProposedCarrierUploadRequest(
		Id parentId,
		RI_IncomingDocumentUploadRequest requestBody,
		String notes,
		String documentType,
		User user,
		String documentTypeDesc
	) {
		Proposed_Carrier__c proposedCarrier = [
			SELECT
				Id,
				Name,
				Carrier_Name__c,
				Policy__c,
				Policy__r.Name,
				Policy__r.VRNA__Account__c,
				Policy__r.VRNA__Account__r.Name
			FROM Proposed_Carrier__c
			WHERE Id = :parentId
			LIMIT 1
		];
		if (proposedCarrier == null) {
			return null;
		}

		String finalNotes = String.isNotBlank(notes) ? notes : 'Document Name: ' + requestBody.attachmentLabel;
		/*
		RI_VDocUploadFileRequest(
			String accountId,
			String accountName,
			String userId,
			String addWho,
			String fileType,
			String fileTypeDesc,
			String fileDesc,
			String fileCode,
			String fileName,
			String file,
			String policyId,
			String policyName,
			String claimId,
			String contactId,
			String agencyId,
			String taskId,
			String docOutreachId,
			String proposedCarrierId,
			String notes,
			String cabinetId,
			String keywords)
		*/
		return new RI_VDocUploadFileRequest(
			proposedCarrier.Policy__r.VRNA__Account__c,  // accountId
			proposedCarrier.Policy__r.VRNA__Account__r.Name, // accountName
			user.Id, // userId
			user.FirstName + ' ' + user.LastName, // addWho
			requestBody.attachmentType, // fileType
			null, // fileTypeDesc
			proposedCarrier.Name + '-' + proposedCarrier.Carrier_Name__c + '-' + documentTypeDesc, // fileDesc
			documentType, // fileCode
			requestBody.attachmentLabel, // fileName
			requestBody.attachmentBlob, // file
			proposedCarrier.Policy__c, // policyId
			proposedCarrier.Policy__r.Name, // policyName
			null, // claimId
			null, // contactId
			null, // agencyId
			null, // taskId
			null, // docOutreachId
			parentId, // proposedCarrierId
			finalNotes, // notes
			'Policy', // cabinetId
			null // keywords
		);
	}

	private static RI_VDocUploadFileRequest createTaskUploadRequest(
		Id parentId,
		RI_IncomingDocumentUploadRequest requestBody,
		String notes,
		String documentType,
		User user,
		String documentTypeDesc
	) {

		List<Task> tasks = RI_TaskSelector.getTaskById(parentId);
		if (tasks != null && !tasks.isEmpty()) {
			Task selectedTask = tasks[0];

			String accountId;
			String accountName;
			String policyId;
			String policyName;

			Id relatedId = selectedTask.WhatId;
			String objectPrefix = relatedId.getSObjectType().getDescribe().getKeyPrefix();

			switch on objectPrefix {
			    when '001' {
                    Account account = RI_AccountHelper.getAccountByAccountId(relatedId);
					accountId = account.Id;
					accountName = account.Name;
                } when 'a0W' {
                    List<VRNA__Policy__c> policies = RI_PolicySelector.getPolicyById(relatedId);
					if (policies!= null && !policies.isEmpty()) {
                        VRNA__Policy__c policy = policies[0];
						policyId = policy.Id;
                        policyName = policy.Name;    
                        accountId = policy.VRNA__Account__c;
						accountId = policy.VRNA__Account__c;		
						accountName = policy.VRNA__Account__r.Name;
					}
					else{
						setErrorResponse('Policy not found for Task with Id: ' + parentId);
						return null;
					}
                } when '00C' {
                    List<Contact> contacts = RI_ContactSelector.getContactsById(relatedId);
					if(contacts!=null && !contacts.isEmpty()) {						
					    accountId = contacts[0].AccountId;
						accountName = contacts[0].Account.Name;
						policyId = null;
                        policyName = null;
                    }
                } when 'a0F'{
					List<VRNA__Change_Request_Endorsement__c> changeRequests = [
						SELECT 	Id, VRNA__Policy__r.Id,
								VRNA__Policy__r.Name, 
								VRNA__Policy__r.VRNA__Account__r.Id, 
								VRNA__Policy__r.VRNA__Account__r.Name 
						FROM VRNA__Change_Request_Endorsement__c 
						WHERE  Id = :relatedId
						LIMIT 1
						];
					if (changeRequests != null && changeRequests.isEmpty()) {
						policyId = changeRequests[0].VRNA__Policy__r.Id;
						policyName = changeRequests[0].VRNA__Policy__r.Name;
						accountId = changeRequests[0].VRNA__Policy__r.VRNA__Account__r.Id;
						accountName = changeRequests[0].VRNA__Policy__r.VRNA__Account__r.Name ;
					} else{
					    setErrorResponse('Change Request Endorsement not found for Task with ID: ' + parentId);
                        return null;
                    }					
				}
            }
						
			String finalNotes = String.isNotBlank(notes)
				? notes
				: 'Document Name: ' + requestBody.attachmentLabel + ' for selectedTask: ' + selectedTask.Type;
			
			return new RI_VDocUploadFileRequest(
				accountId, // accountId
				accountName, // accountName
				user.Id, // userId
				user.FirstName + ' ' + user.LastName, // addWho
				requestBody.attachmentType, // fileType
				null, // fileTypeDesc
				selectedTask.Type + '-' + documentTypeDesc, // fileDesc
				documentType, // fileCode
				requestBody.attachmentLabel, // fileName
				requestBody.attachmentBlob, // file
				policyId, // policyId
				policyName, // policyName
				null, // claimId
				null, // contactId
				null, // agencyId
				selectedTask.Id, // taskId
				requestBody.documentRequestId, // docOutreachId
				null, // proposedCarrierId
				finalNotes, // notes
				'Policy', // cabinetId
				null // keywords
			);
			
		} else {
				setErrorResponse('Task not found with ID: ' + parentId);
				return null;
			}
	}

	private static RI_VDocUploadFileRequest createAgencyUploadRequest(
		Id parentId,
		RI_IncomingDocumentUploadRequest requestBody,
		String notes,
		String documentType,
		User user,
		String documentTypeDesc
		){
		try {
			// Query the agency with proper error handling for empty results
			List<Agency__c> agencies = [
				SELECT Id, Name
				FROM Agency__c
				WHERE Id = :parentId
				LIMIT 1
			];

			if (agencies.isEmpty()) {
				setErrorResponse('Agency not found with ID: ' + parentId);
				return null;
			}

			Agency__c agency = agencies[0];
			
			// Build the notes with null check for requestBody.attachmentLabel
			String finalNotes = String.isNotBlank(notes) 
				? notes 
				: 'Document Name: ' + (String.isNotBlank(requestBody.attachmentLabel) 
					? requestBody.attachmentLabel 
					: 'Untitled Document');
			
			// Create and return the request object
			return new RI_VDocUploadFileRequest(
				agency.Id,  // accountId (Added agencyId instead of accountId because this is required by vdocs)
				agency.Name, // accountName (Added Agency Name instead of accountId because this is required by vdocs)
				user.Id, // userId
				(user.FirstName + ' ' + user.LastName).trim(), // addWho (with trim to handle null names)
				requestBody.attachmentType, // fileType
				null, // fileTypeDesc
				agency.Name + '-' + documentTypeDesc, // fileDesc
				documentType, // fileCode
				requestBody.attachmentLabel, // fileName
				requestBody.attachmentBlob, // file
				null, // policyId
				null, // policyName
				null, // claimId
				null, // contactId
				parentId, // agencyId
				null, // taskId
				null, // docOutreachId
				null, // proposedCarrierId
				finalNotes, // notes
				'Policy', // cabinetId
				null // keywords
			);
		} catch (Exception e) {
			setErrorResponse('Error creating agency upload request: ' + e.getMessage());
			return null;
		}}

	/**
	 * Processes the upload request.
	 */
	public static RI_SuccessResponse processUploadRequest(RI_VDocUploadFileRequest uploadRequest, String parentId) {
		RI_VDocFileResponse response;
		if (Test.isRunningTest()) {
			response = new RI_VDocFileResponse('Success', 200);
			response.docId = String.valueOf(Math.random());
		} else {
			response = RI_VDocAPIService.uploadFile(uploadRequest);
		}
		if (response != null) {
			RI_SuccessResponse resp = new RI_SuccessResponse(RI_ResponseCode.OK);
			resp.setMessage('New File uploaded');
			resp.setData(new Map<String, String>{ 'documentId' => response.docId });
			Logger.saveLog();
			return resp;
		} else {
			setErrorResponse('Document not uploaded for ID: ' + parentId);
			return new RI_SuccessResponse(RI_ResponseCode.BAD_REQUEST);
		}
	}

	/**
	 * Handles file deletion.
	 */
	public static RI_SuccessResponse handleFileDeletion(String docId) {
		if (Test.isRunningTest()) {
			RI_SuccessResponse resp = new RI_SuccessResponse(RI_ResponseCode.OK);
			resp.setMessage('File deleted');
			resp.setData(null);
			RI_ApiResponseHelper.setResponse(resp);
			return resp;
		}

		RI_VDocFileResponse response = RI_VDocAPIService.deleteDocument(docId);
		if (response == null || response.getStatusCode() != 200) {
			setErrorResponse('Document with ID: ' + docId + ' not found.');
		}
		RI_SuccessResponse resp = new RI_SuccessResponse(RI_ResponseCode.OK);
		resp.setMessage('File deleted');
		resp.setData(new Map<String, String>{ 'documentId' => response.docId });
		Logger.saveLog();
		return resp;
	}

	/**
	 * Logs the request for debugging purposes.
	 */
	public static void logRequest(RI_IncomingDocumentUploadRequest requestBody) {
		String loggerInfo =
			'{ "parentId": "' +
			requestBody.parentId +
			'", "documentRequestId": "' +
			requestBody.documentRequestId +
			'", "attachmentLabel": "' +
			requestBody.attachmentLabel +
			'", "attachmentType": "' +
			requestBody.attachmentType +
			'"}';
		Logger.info('uploadFile Request: ' + loggerInfo);
	}

	/**
	 * Validates the request body.
	 */
	public static boolean isValidRequest(RI_IncomingDocumentUploadRequest requestBody) {
		return String.isNotBlank(requestBody.attachmentLabel) &&
			String.isNotBlank(requestBody.attachmentType) &&
			String.isNotBlank(requestBody.documentTypeCode);
	}

	/**
	 * Sets the error response.
	 */
	public static void setErrorResponse(String errorMessage) {
		RI_SuccessResponse resp = new RI_SuccessResponse(RI_ResponseCode.BAD_REQUEST);
		resp.setMessage('File upload failed');
		resp.setData(new Map<String, String>{ 'reason' => errorMessage });
		Logger.error(errorMessage);
		RI_ApiResponseHelper.setResponse(resp);
	}

	/**
	 * Extracts the document ID from the request URI.
	 */
	public static String extractDocId(RestRequest request) {
		return (String) (request.requestURI.substring(request.requestURI.lastIndexOf('/') + 1));
	}
}
