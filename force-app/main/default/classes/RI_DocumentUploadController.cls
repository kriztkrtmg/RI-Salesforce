/**
 * @description       : 
 * @author            : ChangeMeIn@UserSettingsUnder.SFDoc
 * @group             : 
 * @last modified on  : 07-26-2024
 * @last modified by  : ChangeMeIn@UserSettingsUnder.SFDoc
**/
@SuppressWarnings('PMD.ExcessiveParameterList')
public with sharing class RI_DocumentUploadController {
	@AuraEnabled
	public static void saveDocument(
		String base64Data,
		String fileName,
		String fileExtension,
		Id recordId,
		String documentType,
		String notes,
		String customDocumentTypeName
	) {
		try {
			// Validate input parameters
			if (
				String.isEmpty(base64Data) ||
				String.isEmpty(fileName) ||
				String.isEmpty(fileExtension) ||
				recordId == null ||
				String.isEmpty(documentType)
			) {
				throw new IllegalArgumentException('Missing required parameters.');
			}

			// Prepare request body
			RI_IncomingDocumentUploadRequest requestBody = new RI_IncomingDocumentUploadRequest();
			requestBody.parentId = recordId;
			requestBody.attachmentLabel = fileName;
			requestBody.attachmentType = fileExtension;
			requestBody.attachmentBlob = base64Data;
			requestBody.documentTypeCode = documentType;
			requestBody.documentTypeLabel = customDocumentTypeName;

			Schema.SObjectType sObjectType = recordId.getSObjectType();

			RI_VDocUploadFileRequest uploadRequest = RI_InboundDocumentUploadService.createUploadRequest(
				sObjectType,
				recordId,
				requestBody,
				notes
			);

			if (uploadRequest != null) {
				RI_SuccessResponse resp = RI_InboundDocumentUploadService.processUploadRequest(
					uploadRequest,
					requestBody.parentId
				);

				System.debug('Upload Response: ' + resp);
			}
		} catch (Exception e) {
			System.debug('Error in saveDocument: ' + e.getMessage());
			throw e;
		}
	}
	@AuraEnabled(cacheable=true)
	public static List<RI_VDocFileResponse> getUploadedDocuments(Id recordId, String genCode, String keyword) {
		Schema.SObjectType sObjectType = recordId.getSObjectType();
		RI_VDocSearchRequest request;
		if (sObjectType.equals(VRNA__Policy__c.SObjectType)) {
			request = new RI_VDocSearchRequest(null, null, null, recordId, null, null, null, null, genCode, keyword);
		} else if (sObjectType.equals(Account.SObjectType)) {
			request = new RI_VDocSearchRequest(null, null, recordId, null, null, null, null, null, genCode, keyword);
		} else if (sObjectType.equals(Document_Request__c.SObjectType)) {
			request = new RI_VDocSearchRequest(null, null, null, null, null, null, null, recordId, genCode, keyword);
		}
		if (request != null) {
			RI_VDocFileSearchResponse response = RI_VDocAPIService.searchLinkedDocument(request);
			return response.documents;
		}
		return null;
	}
}
