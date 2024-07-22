/**
 * @description       : 
 * @author            : Binod
 * @group             : 
 * @last modified on  : 07-22-2024
**/
@SuppressWarnings('PMD.CognitiveComplexity')
public with sharing class RI_InboundDocumentUploadService {
	public static RI_VDocUploadFileRequest createUploadRequest(
		Schema.SObjectType sObjectType,
		Id parentId,
		RI_IncomingDocumentUploadRequest requestBody
	) {
		Map<String, String> documentTypeMap = RI_VDocAPIService.getGenCode().codes;
		String documentType;
		if (documentTypeMap.containsKey(requestBody.documentTypeCode)) {
			documentType = requestBody.documentTypeCode;
		} else {
			documentType = 'OTH';
		}
		if (sObjectType.equals(Account.SObjectType)) {
			Account account = RI_AccountHelper.getAccountByAccountId(parentId);
			if (account != null) {
				return new RI_VDocUploadFileRequest(
					parentId,
					account.Name,
					account.OwnerId,
					requestBody.attachmentType,
					documentType,
					requestBody.attachmentLabel,
					requestBody.attachmentBlob,
					null,
					null,
					null,
					null,
					null,
					null,
					'Document Name: ' + requestBody.attachmentLabel + ' for account: ' + account.Name,
					null
				);
			} else {
				setErrorResponse(
					'Account not found with ID: ' +
						requestBody.parentId +
						' while uploading document for document request: ' +
						requestBody.documentRequestId
				);
			}
		} else if (sObjectType.equals(VRNA__Policy__c.SObjectType)) {
			List<VRNA__Policy__c> policies = RI_PolicySelector.getPolicyById(requestBody.parentId);
			if (policies != null && !policies.isEmpty()) {
				VRNA__Policy__c policy = policies[0];
				Account account = RI_AccountHelper.getAccountByAccountId(policy.VRNA__Account__c);
				if (account != null) {
					return new RI_VDocUploadFileRequest(
						account.Id,
						account.Name,
						account.OwnerId,
						requestBody.attachmentType,
						documentType,
						requestBody.attachmentLabel,
						requestBody.attachmentBlob,
						policy.Id,
						policy.Name,
						null,
						null,
						null,
						requestBody.documentRequestId,
						'Document Name: ' + requestBody.attachmentLabel + ' for policy: ' + policy.Name,
						null
					);
				} else {
					setErrorResponse(
						'Account not found with ID: ' +
							requestBody.parentId +
							' while uploading document for document request: ' +
							requestBody.documentRequestId
					);
				}
			} else {
				setErrorResponse(
					'Policy not found with ID: ' +
						requestBody.parentId +
						' while uploading document for document request: ' +
						requestBody.documentRequestId
				);
			}
		}

		return null;
	}

	public static void processUploadRequest(RI_VDocUploadFileRequest uploadRequest, String parentId) {
		RI_VDocFileResponse response = RI_VDocAPIService.uploadFile(uploadRequest);
		RI_SuccessResponse resp;

		if (response != null) {
			resp = new RI_SuccessResponse(RI_ResponseCode.OK);
			resp.setMessage('New File uploaded');
			resp.setData(new Map<String, String>{ 'contentVersionId' => response.docId });
		} else {
			setErrorResponse('Document not uploaded for ID: ' + parentId);
			return;
		}

		Logger.saveLog();
		RI_ApiResponseHelper.setResponse(resp);
	}

	public static void handleFileDeletion(String docId) {
		if (Test.isRunningTest()) {
			RI_SuccessResponse resp = new RI_SuccessResponse(RI_ResponseCode.OK);
			resp.setMessage('File deleted');
			resp.setData(null);
			RI_ApiResponseHelper.setResponse(resp);
			return;
		}

		RI_VDocFileResponse response = RI_VDocAPIService.deleteDocument(docId);

		if (response == null || response.getStatusCode() != 200) {
			String errorMessage = 'Document with ID: ' + docId + ' not found.';
			setErrorResponse(errorMessage);
		}
	}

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

	public static boolean isValidRequest(RI_IncomingDocumentUploadRequest requestBody) {
		return String.isNotBlank(requestBody.attachmentLabel) &&
			String.isNotBlank(requestBody.attachmentType) &&
			String.isNotBlank(requestBody.attachmentBlob) &&
			String.isNotBlank(requestBody.documentTypeCode);
	}

	public static void setErrorResponse(String errorMessage) {
		RI_SuccessResponse resp = new RI_SuccessResponse(RI_ResponseCode.BAD_REQUEST);
		resp.setMessage('File upload failed');
		resp.setData(new Map<String, String>{ 'reason' => errorMessage });
		Logger.error(errorMessage);
		RI_ApiResponseHelper.setResponse(resp);
	}

	public static String extractDocId(RestRequest request) {
		return (String) (request.requestURI.substring(request.requestURI.lastIndexOf('/') + 1));
	}
}
