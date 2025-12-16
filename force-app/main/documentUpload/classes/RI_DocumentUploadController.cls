/**
 * @description       : Controller class for handling document upload operations in Salesforce
 * @author            : Binod
 * @last modified on  : 06-26-2025
 **/
public without sharing class RI_DocumentUploadController {
    /**
     * @description Fetches the uploaded documents from the Synergy API.
     * @param recordId The ID of the record to search for.
     * @param genCode The gen code to search for.
     * @param keyword The keyword to search for.
     * @return List<RI_VDocFileResponse> The uploaded documents.
     */
    public static List<RI_VDocFileResponse> getUploadedDocuments(String recordId, String genCode, String keyword) {
        List<RI_SynergyDocumentSearchResponseDto> searchResponse = searchDocuments(recordId, genCode, keyword);

        List<RI_VDocFileResponse> responses = new List<RI_VDocFileResponse>();
        for (RI_SynergyDocumentSearchResponseDto response : searchResponse) {
            RI_VDocFileResponse docResponse = new RI_VDocFileResponse('Success', 200);
            docResponse.fileName = response.fileName;
            docResponse.description = response.description;
            docResponse.addWho = response.addWho;
            docResponse.addDate = response.addDate;
            docResponse.notes = response.notes;
            docResponse.docId = response.docId;
            docResponse.genCode = response.docType;
            responses.add(docResponse);
        }
        return responses;
    }

    /**
     * @description Prepares the upload request for the document upload controller.
     * @param documentUploadRequest The document upload request.
     * @return String The upload request.
     * @throws AuraHandledException if the upload request is not created.
     */
    @AuraEnabled
    public static String prepareUploadRequest(RI_DocumentUploadRequest documentUploadRequest) {
        if (documentUploadRequest == null) {
            Logger.error('Request is null');
            Logger.saveLog();
            throw new AuraHandledException('Request is null');
        }
        return RI_DocumentUploadControllerHelper.getUploadRequest(documentUploadRequest);
    }

    /**
     * @description Searches for documents in the Synergy API.
     * @param recordId The ID of the record to search for.
     * @param genCode The gen code to search for.
     * @param keyword The keyword to search for.
     * @return List<RI_SynergyDocumentSearchResponseDto> The search response.
     */
    @AuraEnabled(cacheable=true)
    public static List<RI_SynergyDocumentSearchResponseDto> searchDocuments(
        Id recordId,
        String genCode,
        String keyword
    ) {
        return RI_DocumentUploadControllerHelper.getSearchResponse(recordId, genCode, keyword);
    }

    /**
     * @description Fetches the Synergy token from the Synergy API.
     * @return String The Synergy token.
     * @throws AuraHandledException if the Synergy token is not found.
     */
    @AuraEnabled
    public static String getSynergyToken() {
        try {
            return RI_SynergyHttpService.getToken();
        } catch (Exception e) {
            Logger.error('Error in fetching Synergy token: ' + e.getMessage());
            Logger.saveLog();
            throw e;
        }
    }

    /**
     * @description Fetches the upload URL from the Renegade Org Settings.
     * @return String The upload URL.
     * @throws AuraHandledException if the upload URL is not found.
     */
    @AuraEnabled
    public static String getUploadUrl() {
        try {
            Renegade_Org_Settings__c settings = Renegade_Org_Settings__c.getOrgDefaults();
            if (settings != null) {
                return settings.Renegade_Base_URL__c + '/synergy/api/v1/vdocs/file/upload';
            }
            throw new AuraHandledException('Failed to get Renegade Org wise Custom Settings');
        } catch (Exception e) {
            Logger.error('Error fetching Synergy upload URL: ' + e.getMessage());
            Logger.saveLog();
            throw e;
        }
    }

    /**
     * @description Fetches the remote upload URL from the Renegade Org Settings.
     * @return String The remote upload URL.
     * @throws AuraHandledException if the remote upload URL is not found.
     */
    public static String getRemoteUploadUrl() {
        try {
            Renegade_Org_Settings__c settings = Renegade_Org_Settings__c.getOrgDefaults();
            if (settings != null) {
                return settings.Renegade_Base_URL__c + '/synergy/api/v1/vdocs/file/remoteUpload';
            }
            throw new AuraHandledException('Failed to get Renegade Org wise Custom Settings');
        } catch (Exception e) {
            Logger.error('Error fetching Synergy remote upload URL: ' + e.getMessage());
            Logger.saveLog();
            throw e;
        }
    }

    /**
     * @description Fetches the Synergy base URL from the Renegade Org Settings.
     * @return String The Synergy base URL.
     * @throws AuraHandledException if the Synergy base URL is not found.
     */
    @AuraEnabled(cacheable=true)
    public static String getSynergyVDocsBaseUrl() {
        try {
            Renegade_Org_Settings__c settings = Renegade_Org_Settings__c.getOrgDefaults();
            if (settings != null) {
                return settings.Renegade_Base_URL__c + '/synergy/api/v1/vdocs/file';
            }
            throw new AuraHandledException('Failed to get Renegade Org wise Custom Settings');
        } catch (Exception e) {
            Logger.error('Error fetching Synergy base URL: ' + e.getMessage());
            Logger.saveLog();
            throw e;
        }
    }

    /**
     * @description Creates an E&O event for a given document.
     * @param eventData The event data.
     * @return Event The created event.
     * @throws AuraHandledException if the user does not have permission to create events.
     */
    @AuraEnabled
    public static Event createEvent(Map<String, Object> eventData) {
        return RI_DocumentUploadControllerHelper.createEvent(eventData);
    }

    /**
     * @description Checks if an E&O event exists for a given document.
     * @param whatId The ID of the record that the event is associated with.
     * @param documentId The ID of the document that the event is associated with.
     * @return Boolean True if an E&O event exists, false otherwise.
     */
    @AuraEnabled
    public static Boolean isEAndOEvent(Id whatId, String documentId) {
        if (!Schema.sObjectType.Event.isAccessible()) {
            throw new AuraHandledException('You do not have permission to view events');
        }
        List<Event> events = [
            SELECT Id
            FROM Event
            WHERE Document_E_O_Checked__c = TRUE AND Veruna_Document_ID__c = :documentId
            ORDER BY CreatedDate DESC
        ];
        if (events == null || events.size() == 0) {
            return false;
        }
        return true;
    }

    /**
     * @description Fetches the Precis base URL from the Renegade Org Settings.
     * @return String The Precis base URL.
     * @throws AuraHandledException if the Precis base URL is not found.
     */
    @AuraEnabled(cacheable=true)
    public static String getPrecisBaseUrl() {
        try {
            Renegade_Org_Settings__c settings = Renegade_Org_Settings__c.getOrgDefaults();
            if (settings != null) {
                return settings.Renegade_Base_URL__c + '/precis/public/api/v1';
            }
            throw new AuraHandledException('Failed to get Renegade Org wise Custom Settings');
        } catch (Exception e) {
            Logger.error('Error fetching Precis base URL: ' + e.getMessage());
            Logger.saveLog();
            throw e;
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
            RI_DocumentUploadRequest request = new RI_DocumentUploadRequest();
            request.fileName = fileName;
            request.fileExtension = fileExtension;
            request.fileType = fileType;
            request.fileUrl = fileUrl;
            request.externalId = externalId;
            request.recordId = externalId;

            String uploadRequest = prepareUploadRequest(request);

            // Adding the fileUrl to the upload request without changing prepareUploadRequest
            Map<String, Object> requestMap = (Map<String, Object>) JSON.deserializeUntyped(uploadRequest);
            requestMap.put('file', fileUrl);
            String finalRequest = JSON.serialize(requestMap);
            Logger.info('Final upload request: ' + finalRequest);
            Logger.saveLog();

            // Get token and upload URL
            String token = getSynergyToken();
            if (token == null) {
                Logger.error('Failed to get token');
                Logger.saveLog();
                HttpResponse errorResponse = new HttpResponse();
                errorResponse.setStatusCode(401);
                errorResponse.setBody('{"error": "Failed to get token"}');
                return errorResponse;
            }
            String remoteUploadUrl = getRemoteUploadUrl();
            if (remoteUploadUrl == null) {
                Logger.error('Failed to get upload URL');
                Logger.saveLog();
                HttpResponse errorResponse = new HttpResponse();
                errorResponse.setStatusCode(500);
                errorResponse.setBody('{"error": "Failed to get upload URL"}');
                return errorResponse;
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
            HttpResponse errorResponse = new HttpResponse();
            errorResponse.setStatusCode(500);
            errorResponse.setBody('{"error": "' + e.getMessage() + '"}');
            return errorResponse;
        }
    }
}
