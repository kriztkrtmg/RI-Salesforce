
@RESTResource(urlMapping='/document/upload/helper/*')
global with sharing class RI_InboundDocumentUploadRestAPI {
	@httpPost
	global static void buildUploadRequest() {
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
					String stringUploadRequest = JSON.serialize(uploadRequest);
					RI_ApiResponseHelper.setResponse(stringUploadRequest);
				}
			}
		} catch (Exception ex) {
			RI_InboundDocumentUploadService.setErrorResponse(ex.getMessage());
		}
	}
}
