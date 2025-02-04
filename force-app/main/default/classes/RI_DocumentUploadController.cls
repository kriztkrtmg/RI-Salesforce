/**
 * @description       : Controller class for handling document upload operations in Salesforce
 * @author            : Binod
 * @last modified on  : 02-04-2025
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

	@AuraEnabled
	public static String prepareUploadRequest(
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
				String.isEmpty(fileName) ||
				String.isEmpty(fileExtension) ||
				recordId == null ||
				String.isEmpty(documentType)
			) {
				throw new IllegalArgumentException('Missing required parameters.');
			}

			fileName = RI_Utils.getSanitizedFileName(fileName);

			// Prepare request body
			RI_IncomingDocumentUploadRequest requestBody = new RI_IncomingDocumentUploadRequest();
			requestBody.parentId = recordId;
			requestBody.attachmentLabel = fileName;
			requestBody.attachmentType = fileExtension;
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
				Logger.info('Generated upload request :' + JSON.serialize(uploadRequest));
				Logger.saveLog();
				return JSON.serialize(uploadRequest);
			} else {
				Logger.error('Failed to create Upload Request metadata');
				Logger.saveLog();
				throw new AuraHandledException('Could not create Upload Request metdata');
			}
		} catch (Exception e) {
			Logger.error('Error in prepareUploadRequest: ' + e.getMessage());
			Logger.saveLog();
         	throw e;
		}
	}

	//@Deprecated
	//use searchDocuments(..) method instead.
	@AuraEnabled(cacheable=true)
	public static List<RI_VDocFileResponse> getUploadedDocuments(Id recordId, String genCode, String keyword) {
		Schema.SObjectType sObjectType = recordId.getSObjectType();
		RI_VDocSearchRequest request;
		if (sObjectType.equals(VRNA__Policy__c.SObjectType)) {
			request = new RI_VDocSearchRequest(null, null, null, recordId, null, null, null, null, null, genCode, keyword);
		} else if (sObjectType.equals(Account.SObjectType)) {
			request = new RI_VDocSearchRequest(recordId, null, null, null, null, null, null, null, null, genCode, keyword);
		} else if (sObjectType.equals(Document_Request__c.SObjectType)) {
			request = new RI_VDocSearchRequest(null, null, null, null, null, null, null, recordId, null, genCode, keyword);
		} else if (sObjectType.equals(VRNA__Claims__c.SObjectType)) {
			request = new RI_VDocSearchRequest(null, null, null, null, recordId, null, null, null, null, genCode, keyword);
		} else if (sObjectType.equals(Task.SObjectType)) {
			request = new RI_VDocSearchRequest(null, null, null, null, null, recordId, null, null, null, genCode, keyword);
		} else if (sObjectType.equals(Proposed_Carrier__c.SObjectType)) {
			request = new RI_VDocSearchRequest( null, null, null, null, null, null, null, null, recordId, genCode, keyword);
		}
		if (request != null) {
			RI_VDocFileSearchResponse response = RI_VDocAPIService.searchLinkedDocument(request);
			return response.documents;
		}
		return null;
	}

	
	@AuraEnabled(cacheable=true)
	public static List<RI_SynergyDocumentSearchResponseDto> searchDocuments(Id recordId, String genCode, String keyword) {
		Schema.SObjectType sObjectType = recordId.getSObjectType();
		RI_VDocSearchRequestDto request;
		if (sObjectType.equals(VRNA__Policy__c.SObjectType)) {
			request = new RI_VDocSearchRequestDto(null, null, null, recordId, null, null, null, null, genCode, keyword);
		} else if (sObjectType.equals(Account.SObjectType)) {
			request = new RI_VDocSearchRequestDto(recordId, null, null, null, null, null, null, null, genCode, keyword);
		} else if (sObjectType.equals(Document_Request__c.SObjectType)) {
			request = new RI_VDocSearchRequestDto(null, null, null, null, null, null, null, recordId, genCode, keyword);
		} else if (sObjectType.equals(VRNA__Claims__c.SObjectType)) {
			request = new RI_VDocSearchRequestDto(null, null, null, null, recordId, null, null, null, genCode, keyword);
		} else if (sObjectType.equals(Task.SObjectType)) {
			request = new RI_VDocSearchRequestDto(null, null, null, null, null, recordId, null, null, genCode, keyword);
		}
		if (request != null) {
			return RI_VDocAPIService.searchDocuments(request);
		}
		return null;
	}

	@AuraEnabled
	public static String getSynergyToken() {
		try {
			return RI_SynergyHttpService.getToken();
		} catch (Exception e) {
			System.debug('Error in fetching Synergy token: ' + e.getMessage());
			throw e;
		}
	}

	@AuraEnabled(cacheable=true)
	public static String getUploadUrl() {
		try {
			Renegade_Org_Settings__c settings = Renegade_Org_Settings__c.getOrgDefaults();
			if (settings != null) {
				return settings.Renegade_Base_URL__c + '/synergy/api/v1/vdocs/file/upload';
			}
			throw new AuraHandledException('Failed to get Renegade Org wise Custom Settings');
		} catch (Exception e) {
			System.debug('Error Creating Synergy Upload URL: ' + e.getMessage());
			throw e;
		}
	}

	@AuraEnabled(cacheable=true)
	public static String getRemoteUploadUrl() {
		try {
			Renegade_Org_Settings__c settings = Renegade_Org_Settings__c.getOrgDefaults();
			if (settings != null) {
				return settings.Renegade_Base_URL__c + '/synergy/api/v1/vdocs/file/remoteUpload';
			}
			throw new AuraHandledException('Failed to get Renegade Org wise Custom Settings');
		} catch (Exception e) {
			System.debug('Error Creating Synergy Upload URL: ' + e.getMessage());
			throw e;
		}
	}

	@AuraEnabled(cacheable=true)
	public static String getSynergyVDocsBaseUrl() {
		try{
			Renegade_Org_Settings__c settings = Renegade_Org_Settings__c.getOrgDefaults();
			if(settings != null){
				return settings.Renegade_Base_URL__c + '/synergy/api/v1/vdocs/file';
			}
			throw new AuraHandledException('Failed to get Renegade Org wise Custom Settings');

		}catch(Exception e){
			System.debug('Error Creating Synergy Upload URL: ' + e.getMessage());
			throw e;
		}
	}

	@AuraEnabled(cacheable=true)
	public static String getPrecisBaseUrl() {
		try {
			Renegade_Org_Settings__c settings = Renegade_Org_Settings__c.getOrgDefaults();
			if (settings != null) {
				return settings.Renegade_Base_URL__c + '/precis/public/api/v1';
			}
			throw new AuraHandledException('Failed to get Renegade Org wise Custom Settings');
		} catch (Exception e) {
			System.debug('Error Creating Precis Base URL: ' + e.getMessage());
			throw e;
		}
	}

	/**
 	* @description       : Fetches a file from a given URL using an HTTP GET request.
	* @param fileUrl     : The URL from which the file will be fetched.
	* @return            : HttpResponse object containing the response from the GET request.
	**/
	private static HttpResponse fetchFileFromUrl(String fileUrl) {
		try{
			Logger.info('Fetching file from URL: ' + fileUrl);
			HttpRequest req = new HttpRequest();
			req.setEndpoint(fileUrl);
			req.setMethod('GET');
			Http http = new Http();
			HttpResponse resp = http.send(req);
			Logger.info('Successfuly fetched file from URL with code: ' + resp.getStatusCode());
			return resp;
		}
		catch(Exception e){
			Logger.error('Error Fetching File from URL: ' + e.getMessage());
			return null;
		}
		finally{
			Logger.saveLog();
		}
	}

	/**
	* @description       : Fetches a file from a given URL and uploads it to a specified location.
	* @param fileName    : The name of the file to be uploaded.
	* @param fileExtension : The extension of the file to be uploaded.
	* @param fileType    : The type of the file to be uploaded.
	* @param fileUrl     : The URL from which the file will be fetched.
	* @param externalId  : The external identifier associated with the file.
	* @return            : HttpResponse object containing the response from the upload operation.
	**/
	@SuppressWarnings('PMD.ExcessiveParameterList')
	public static HttpResponse fetchAndUploadFile(
			String fileName,
			String fileExtension, 
			String fileType, 
			String fileUrl, 
			String externalId
		) {
        try {
            // Fetch file
            HttpResponse fileResponse = fetchFileFromUrl(fileUrl);

			if (fileResponse == null) {
				Logger.error('Failed fetching file from URL: ' + fileUrl);
				Logger.saveLog();
				return null;
			}
			if (fileResponse.getStatusCode() != 200) {
				Logger.error('Failed to fetch file. Status: ' + fileResponse.getStatusCode());
				Logger.saveLog();
				return fileResponse;
			}         
			String uploadRequest = prepareUploadRequest(
				fileName, 
				fileExtension, 
				externalId, 
				fileType, 
				null, 
				null
			);

			// Adding the fileUrl to the upload request without changing prepareUploadRequest
			Map<String, Object> requestMap = (Map<String, Object>)JSON.deserializeUntyped(uploadRequest);
			requestMap.put('file', fileUrl);
			String finalRequest = JSON.serialize(requestMap);
			Logger.info('Final upload request: ' + finalRequest);
			Logger.saveLog();

            // Get token and upload URL
            String token = getSynergyToken();
			if (token == null) {
				Logger.error('Failed to get token');
				Logger.saveLog();
				return null;
			}
			String remoteUploadUrl = getRemoteUploadUrl();
			if (remoteUploadUrl == null) {
				Logger.error('Failed to get upload URL');
				Logger.saveLog();
				return null;
			}
			// Upload file
			return RI_SynergyHttpService.sendHttpRequest(
				'POST', 
				remoteUploadUrl, 
				token, 
				finalRequest,
				'application/json'
			);				
        } catch (Exception e) {
            Logger.error('Error uploading file: ' + e.getMessage());
            Logger.saveLog();
            return null;
        }
    }
}
