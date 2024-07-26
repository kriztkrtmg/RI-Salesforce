@RESTResource(urlMapping='/document/upload/*')
global with sharing class RI_InboundDocumentUploadAPI {
	@httpPost
	global static void doPost() {
		try {
			RI_IncomingDocumentUploadRequest requestBody = (RI_IncomingDocumentUploadRequest) JSON.deserialize(
				RestContext.request.requestBody.toString(),
				RI_IncomingDocumentUploadRequest.class
			);
			RI_InboundDocumentUploadService.logRequest(requestBody);
			if (RI_InboundDocumentUploadService.isValidRequest(requestBody)) {
				Id parentId = (Id) requestBody.parentId;
				Schema.SObjectType sObjectType = parentId.getSObjectType();
				RI_VDocUploadFileRequest uploadRequest = RI_InboundDocumentUploadService.createUploadRequest(
					sObjectType,
					parentId,
					requestBody,
					null
				);
				if (uploadRequest != null) {
					RI_ApiResponseHelper.setResponse(
						RI_InboundDocumentUploadService.processUploadRequest(uploadRequest, requestBody.parentId)
					);
				}
			}
		} catch (Exception ex) {
			RI_InboundDocumentUploadService.setErrorResponse(ex.getMessage());
		}
	}

	@HttpDelete
	global static void doDelete() {
		try {
			Logger.info('DeleteFile Request: ' + RestContext.request.requestURI);
			RestRequest request = RestContext.request;
			String docId = RI_InboundDocumentUploadService.extractDocId(request);

			if (docId != null) {
				RI_ApiResponseHelper.setResponse(RI_InboundDocumentUploadService.handleFileDeletion(docId));
			}

			Logger.saveLog();
		} catch (Exception ex) {
			RI_InboundDocumentUploadService.setErrorResponse(ex.getMessage());
		}
	}
}
