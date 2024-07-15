/**
 * @description       : Service class for VDoc Management
 * @author            : ArijeetC
 * @group             :
 * @last modified on  : 07-15-2024
 **/
@SuppressWarnings('PMD.ExcessiveParameterList, PMD.CognitiveComplexity')
public with sharing class RI_VDocAPIService {
    private static final String DOC_ROOT_ENDPOINT = 'https://vrdataservice.officescope.com/api';
    private static final String FILE_ROOT_ENDPOINT = 'https://vrfileservice.officescope.com/api';
    private static final String FILEROOM_ENDPOINT = '/filerooms/default';
    private static final String CABINET_ENDPOINT = '/cabinets/cabinet?name=';
    private static final String GET_FOLDER_ENDPOINT = '/folders/search';
    private static final String CREATE_FOLDER_ENDPOINT = '/folders/create';
    private static final String UPLOAD_FILE_ENDPOINT = '/files/upload2?cabinetId=';
    private static final String LINK_ENDPOINT = '/documents/create2';
    private static final String SEARCH_FILE_ENDPOINT = '/documents/search';
    private static final String DELETE_FILE_ENDPOINT = '/documents/delete?docId=';
    private static final String DOWNLOAD_FILE_ENDPOINT = '/files/download?docId='; 
    private static final String DEFAULT_CABINET = 'Policy';
    private static final String DEFAULT_TYPE = 'POLICY';
    private static final String DEFAULT_ATTACH_KEY = 'A';
    private static final String DESC_ID = '00000000-0000-0000-0000-000000000000';
    private static final String ENCODED_CONTENT_TYPE = 'application/x-www-form-urlencoded';
    private static final String JSON_CONTENT_TYPE = 'application/json';
    private static final String SUCCESS = 'Success';
    
    public static RI_VDocAuthTokenResponse getToken() {

        RI_VDocs_Creds__c settings = RI_VDocs_Creds__c.getOrgDefaults();
        if(null != settings){
            String body = 'username=' + EncodingUtil.urlEncode(settings.user_name__c, 'UTF-8') +
                '&password=' + EncodingUtil.urlEncode(settings.password__c, 'UTF-8') +
                '&client_id=' + EncodingUtil.urlEncode(settings.client_id__c, 'UTF-8') +
                '&client_secret=' + EncodingUtil.urlEncode(settings.client_secret__c, 'UTF-8') +
                '&grant_type=' + EncodingUtil.urlEncode('password', 'UTF-8');
            
            HttpResponse response = RI_VDocHTTPUtilService.sendHttpRequest('POST',  settings.url__c
                    , null, body, null, null, ENCODED_CONTENT_TYPE);
            
            if (response.getStatusCode() == 200) {
                try{
                    RI_VDocAuthTokenResponse tokenResponse = (RI_VDocAuthTokenResponse)JSON.deserialize(
                        response.getBody(), RI_VDocAuthTokenResponse.class);
                    Logger.info('RI_VDocAPIService: Received token');
                    tokenResponse.setMessage(SUCCESS);
                    tokenResponse.setStatusCode(200);
                    return tokenResponse;
                }
                catch(Exception e){
                    Logger.error('RI_VDocAPIService: Failed to deserialize response');
                    return new RI_VDocAuthTokenResponse('JSON deserialization error', 500);
                }
            } else {
                Logger.error('RI_VDocAPIService: Failed to get token. Status: '
                    + response.getStatusCode() + ' ' + response.getStatus());
                return new RI_VDocAuthTokenResponse('Token not available', response.getStatusCode());
            }
        }
        else{
            Logger.error('RI_VDocAPIService: Token Credentials Unavailable');
            return new RI_VDocAuthTokenResponse('Token Credentials Unavailable', 500);
        }
    }
    
    public static RI_VDocGetFileRoomResponse getFileRoom(String token) {
        HttpResponse response = RI_VDocHTTPUtilService.sendHttpRequest(
                'GET', DOC_ROOT_ENDPOINT + FILEROOM_ENDPOINT, token, null, null, null, null);
        if (response.getStatusCode() == 200) {
            try{
                RI_VDocGetFileRoomResponse fileRoomResponse = (RI_VDocGetFileRoomResponse)
                    JSON.deserialize(response.getBody(), RI_VDocGetFileRoomResponse.class);
                Logger.info('RI_VDocAPIService: Got fileRoom: '+ fileRoomResponse.roomId);
                fileRoomResponse.setMessage(SUCCESS);
                fileRoomResponse.setStatusCode(200);
                return fileRoomResponse;
            }
            catch(Exception e){
                Logger.error('Failed to deserialize response');
                return new RI_VDocGetFileRoomResponse('JSON deserialization error', 500);
            }
        } else {
            Logger.error('Failed to get fileRoom. Status: '
                + response.getStatusCode() + ' ' + response.getStatus());
            return new RI_VDocGetFileRoomResponse('FileRoom not available', response.getStatusCode());
        }
    }
    
    public static RI_VDocGetCabinetResponse getCabinet(String cabinetName, String roomId, String token) {
        HttpResponse response = RI_VDocHTTPUtilService.sendHttpRequest(
                'GET', DOC_ROOT_ENDPOINT + CABINET_ENDPOINT + DEFAULT_CABINET , token, null, null, null, null);
        if (response.getStatusCode() == 200) {
            try{
                RI_VDocGetCabinetResponse responseJson = (RI_VDocGetCabinetResponse) 
                        JSON.deserialize(response.getBody(), RI_VDocGetCabinetResponse.class);             
                if (responseJson != null && responseJson.cabinetTitle != null && responseJson.cabinetTitle.equals(cabinetName)) {
                        Logger.info('RI_VDocAPIService: Got cabinet: '+ responseJson.cabinetId);     
                        return new RI_VDocGetCabinetResponse(responseJson.cabinetId, responseJson.cabinetTitle, 
                        responseJson.path, responseJson.status, responseJson.filecabinetId, SUCCESS, 200);
                }        
                Logger.error('RI_VDocAPIService: Cabinet not available');               
                return new RI_VDocGetCabinetResponse('Cabinet not available', 400);
            }
            catch(Exception e){
                Logger.error('RI_VDocAPIService: Failed to deserialize response');
                return new RI_VDocGetCabinetResponse('JSON deserialization error', 500);
            }   
        } else {
            Logger.error('RI_VDocAPIService: Failed to get Cabinet. Status: '
                + response.getStatusCode() + ' ' + response.getStatus());
            return new RI_VDocGetCabinetResponse('Failed to get Cabinet', response.getStatusCode());
        }
    }
    
    public static RI_VDocFolderResponse getFolder(RI_VDocFolderRequest request, String token) {
        String body = JSON.serialize(request);
        HttpResponse response = RI_VDocHTTPUtilService.sendHttpRequest(
            'POST', DOC_ROOT_ENDPOINT + GET_FOLDER_ENDPOINT, token, body, null, null, JSON_CONTENT_TYPE);
        if (response.getStatusCode() == 200) {
            try{
                List<RI_VDocFolderResponse> responseJson = 
                    (List<RI_VDocFolderResponse>) JSON.deserialize(response.getBody(), List<RI_VDocFolderResponse>.class);            
                if (responseJson != null) {
                    for (RI_VDocFolderResponse folderData : responseJson) {
                        if (folderData.folderId != null && folderData.folderAlias.equals(request.folderAlias)) {
                            Logger.info('RI_VDocAPIService: Got Folder: '+ folderData.folderId);     
                            return new RI_VDocFolderResponse(folderData.folderId, folderData.folderName, folderData
                            .folderAlias, folderData.parentFolderId, folderData.fileRoomId, folderData.cabinetId,
                            folderData.status, SUCCESS, 200);
                        }
                    }
                }      
                Logger.error('RI_VDocAPIService: Folder not available');  
                return new RI_VDocFolderResponse('Folder not available', 400);
            }
            catch(Exception e){
                Logger.error('RI_VDocAPIService: Failed to deserialize response');
                return new RI_VDocFolderResponse('JSON deserialization error', 500);
            }
        } else {
            Logger.error('RI_VDocAPIService: Failed to get Folder. Status: '
            + response.getStatusCode() + ' ' + response.getStatus());
            return new RI_VDocFolderResponse('Failed to get Folder', response.getStatusCode());
        }
    }
    
    public static RI_VDocFolderResponse createFolder(RI_VDocCreateFolderRequest folderRequest, String token) {
        String body = JSON.serialize(folderRequest);
        HttpResponse httpResponse = RI_VDocHTTPUtilService.sendHttpRequest(
            'POST', DOC_ROOT_ENDPOINT + CREATE_FOLDER_ENDPOINT, token, body, null, null, JSON_CONTENT_TYPE);
        if (httpResponse.getStatusCode() == 200) {
            try{
                RI_VDocFolderResponse response = (RI_VDocFolderResponse) 
                        JSON.deserialize(httpResponse.getBody(), RI_VDocFolderResponse.class);
                if (response != null) {                     
                    Logger.info('RI_VDocAPIService: Got folder: '+ response.folderId);       
                    return new RI_VDocFolderResponse(response.folderId, response.folderName, response
                    .folderAlias, response.parentFolderId, response.fileRoomId, response.cabinetId,
                    response.status, SUCCESS, 200);
                }      
                Logger.error('RI_VDocAPIService: Folder not created');  
                return new RI_VDocFolderResponse('Folder not created', httpResponse.getStatusCode());
            }
            catch(Exception e){
                Logger.error('RI_VDocAPIService: Failed to deserialize response');
                return new RI_VDocFolderResponse('JSON deserialization error', 500);
            }
        } else {
            Logger.error('RI_VDocAPIService: Failed to create Folder. Status: '
                + httpResponse.getStatusCode() + ' ' + httpResponse.getStatus());
            return new RI_VDocFolderResponse('Failed to create Folder', httpResponse.getStatusCode());
        }
    }
    
    public static RI_VDocCreateFileResponse createFile(RI_VDocCreateFileRequest fileRequest, String token) {
        
        HttpResponse httpResponse = RI_VDocHTTPUtilService.sendHttpRequest(
            'POST', FILE_ROOT_ENDPOINT + UPLOAD_FILE_ENDPOINT + fileRequest.cabinetId
                    , token, null , fileRequest.file, fileRequest.fileName, null);
        if (httpResponse.getStatusCode() == 200) {
            try{    
                RI_VDocCreateFileResponse response = (RI_VDocCreateFileResponse)
                    JSON.deserialize(httpResponse.getBody(), RI_VDocCreateFileResponse.class);
                if (response != null) {                  
                    Logger.info('RI_VDocAPIService: Created File: '+ response.docId);   
                    return new RI_VDocCreateFileResponse(response.status, response.docId, response.docPath
                    , response.docSignature, response.encryptedFileSize,  SUCCESS, 200);
                }
                Logger.error('RI_VDocAPIService: File not created');
                return new RI_VDocCreateFileResponse('File not created', 500);
            }
            catch(Exception e){
                Logger.error('RI_VDocAPIService: Failed to deserialize response');
                return new RI_VDocCreateFileResponse('JSON deserialization error', 500);
            }
        }
        else {
            Logger.error('Failed to create File. Status: '
                + httpResponse.getStatusCode() + ' ' + httpResponse.getStatus());
            return new RI_VDocCreateFileResponse('Failed to create File', httpResponse.getStatusCode());
        }
    }
                                
    
    public static RI_VDocFileResponse linkFile(RI_VDocLinkFileRequest linkRequest, String token) {
        String body =  JSON.serialize(linkRequest);
        HttpResponse httpResponse = RI_VDocHTTPUtilService.sendHttpRequest(
            'POST', DOC_ROOT_ENDPOINT + LINK_ENDPOINT, token, body, null, null, JSON_CONTENT_TYPE);
        if (httpResponse.getStatusCode() == 200) {
            RI_VDocFileResponse response = (RI_VDocFileResponse) JSON.deserialize(
                    httpResponse.getBody(),RI_VDocFileResponse.class);
            return new RI_VDocFileResponse(
                linkRequest.attachKey,
                linkRequest.attachClientId,
                linkRequest.genCode,
                linkRequest.custCode,
                linkRequest.description,
                null,
                linkRequest.notes,
                linkRequest.data1,
                linkRequest.data2,
                response.docId,
                linkRequest.docSignature,
                linkRequest.folderId,
                linkRequest.addWho,
                null,
                linkRequest.fileName,
                linkRequest.fileRoomId,
                linkRequest.cabinetId,
                linkRequest.custDesUserName,
                'Success fully uploaded file', 
                200);
        }
        else {
            Logger.error('RI_VDocAPIService: Failed to link File. Status: '
            + httpResponse.getStatusCode() + ' ' + httpResponse.getStatus());
            return new RI_VDocFileResponse('Failed to link File', httpResponse.getStatusCode());
        }
    }
    
    public static RI_VDocFileSearchResponse searchLinkedDocument(RI_VDocSearchRequest searchRequest) {
        RI_VDocAuthTokenResponse tokenResponse = getToken();
        if (tokenResponse.access_token == null){
            return new RI_VDocFileSearchResponse('RI_VDocAPIService: Token not available', 500);
        }
        String body = JSON.serialize(searchRequest,true);
        HttpResponse httpResponse = RI_VDocHTTPUtilService.sendHttpRequest(
            'POST', DOC_ROOT_ENDPOINT + SEARCH_FILE_ENDPOINT
                    , tokenResponse.access_token, body, null, null, JSON_CONTENT_TYPE);

        if (httpResponse.getStatusCode() == 200) {
            try{
                List<RI_VDocFileResponse> response = (List<RI_VDocFileResponse>)    
                     JSON.deserialize(httpResponse.getBody(), List<RI_VDocFileResponse>.class);
                if (response != null) {
                    Logger.info('RI_VDocAPIService: Found linked documents: '+ response.size());
                    return new RI_VDocFileSearchResponse(response, SUCCESS,200);

                }
                Logger.error('RI_VDocAPIService: No data found');
                return new RI_VDocFileSearchResponse('No data found', 400);
            }
            catch(Exception e){
                Logger.error('RI_VDocAPIService: Failed to deserialize response');
                return new RI_VDocFileSearchResponse('Failed to deserialize response', 500);
            }
        }
        else {
            Logger.error('RI_VDocAPIService: Failed to search linked documents. Status: '
             + httpResponse.getStatusCode() + ' ' + httpResponse.getStatus());
            return new RI_VDocFileSearchResponse('Failed to search linked documents', httpResponse.getStatusCode());
        }        
    }

    public static RI_VDocFileResponse deleteDocument(String docId) {
        RI_VDocAuthTokenResponse tokenResponse = getToken();
        if (tokenResponse.access_token == null){
            return new RI_VDocFileResponse('RI_VDocAPIService: Token not available', 500);
        }
        HttpResponse httpResponse = RI_VDocHTTPUtilService.sendHttpRequest(
            'DELETE', DOC_ROOT_ENDPOINT + DELETE_FILE_ENDPOINT + docId
                , tokenResponse.access_token, null, null, null, null);
        if (httpResponse.getStatusCode() == 200) {
            return new RI_VDocFileResponse(SUCCESS, 200);
        }
        else {
            Logger.error('RI_VDocAPIService: Failed to delete file. Status:' 
                + httpResponse.getStatusCode() + ' ' + httpResponse.getStatus());
            return new RI_VDocFileResponse('Failed to delete file', httpResponse.getStatusCode());
        }
    }

    public static RI_VDocDownloadFileResponse downloadDocument(String docId) {
        RI_VDocAuthTokenResponse tokenResponse = getToken();
        if (tokenResponse.access_token == null){
            return new RI_VDocDownloadFileResponse('RI_VDocAPIService: Token not available', 500);
        }
        HttpResponse httpResponse = RI_VDocHTTPUtilService.sendHttpRequest(
            'GET', FILE_ROOT_ENDPOINT + DOWNLOAD_FILE_ENDPOINT + docId
                , tokenResponse.access_token, null, null, null, null);  
        if (httpResponse.getStatusCode() == 200) {
            return new RI_VDocDownloadFileResponse(httpResponse.getBody(), SUCCESS, 200);
        }
        else {
            Logger.error('RI_VDocAPIService: Failed to download file. Status:' 
                    + httpResponse.getStatusCode() + ' ' + httpResponse.getStatus());
            return new RI_VDocDownloadFileResponse('Failed to download file', httpResponse.getStatusCode());
        }
    }

    @SuppressWarnings('PMD.CognitiveComplexity, PMD.OneDeclarationPerLine')
    public static RI_VDocFileResponse uploadFile(RI_VDocUploadFileRequest uploadRequest) {
        
        RI_VDocAuthTokenResponse tokenResponse = getToken();
        if (tokenResponse.access_token == null){
            return new RI_VDocFileResponse('RI_VDocAPIService: Token not available', 500);
        }

        RI_VDocGetFileRoomResponse fileRoomResponse = getFileRoom(tokenResponse.access_token);
        if(fileRoomResponse.roomId == null){
            return new RI_VDocFileResponse('RI_VDocAPIService: FileRoom not available', 500);
        }

        RI_VDocGetCabinetResponse cabinetResponse =  getCabinet(DEFAULT_CABINET, fileRoomResponse.roomId , tokenResponse.access_token);
        if(cabinetResponse.cabinetId ==null){
            return new RI_VDocFileResponse('RI_VDocAPIService: Cabinet not available', 500);
        }

        String folderId, folderAlias, folderName;
        if (uploadRequest.accountId != null) { 
            folderAlias =  uploadRequest.accountId;
            folderName = uploadRequest.accountName;
        } else {
            Logger.error('RI_VDocAPIService: Invalid request without folder details' );
            return new RI_VDocFileResponse('RI_VDocAPIService: Invalid Request without AccountID'
                        , 400);
        }
        if (uploadRequest.policyId != null) { 
            folderAlias =  uploadRequest.policyId;
            folderName = uploadRequest.policyName;
        }
        RI_VDocFolderRequest getFolderRequest = new RI_VDocFolderRequest(folderAlias
                , fileRoomResponse.roomId, cabinetResponse.cabinetId);
        RI_VDocFolderResponse folderResponse = getFolder(getFolderRequest, tokenResponse.access_token);

        if(folderResponse.getStatusCode() == 200 && folderResponse.folderId != null){
            folderId = folderResponse.folderId;
        } else if(folderResponse.getStatusCode() == 400 || folderResponse.getStatusCode() == 404){
            RI_VDocCreateFolderRequest createFolderRequest = 
                new RI_VDocCreateFolderRequest(folderName, folderAlias, null, 
                    fileRoomResponse.roomId, cabinetResponse.cabinetId);
            RI_VDocFolderResponse createFolderResponse = createFolder(createFolderRequest, tokenResponse.access_token);
            if(createFolderResponse.getStatusCode() == 200 && createFolderResponse.folderId != null){
                folderId = createFolderResponse.folderId;
            }
            else {
                return new RI_VDocFileResponse('RI_VDocAPIService: Folder not created'
                        , createFolderResponse.getStatusCode());
            }
        } else {
            return new RI_VDocFileResponse('RI_VDocAPIService: Folder not available', folderResponse.getStatusCode());
        }

        RI_VDocCreateFileRequest createFileRequest = new RI_VDocCreateFileRequest(cabinetResponse.cabinetId
            , uploadRequest.file, uploadRequest.fileName);
        RI_VDocCreateFileResponse createFileResponse = createFile(createFileRequest, tokenResponse.access_token);
        if(createFileResponse.getStatusCode() != 200 || createFileResponse.docId == null){
            return new RI_VDocFileResponse('RI_VDocAPIService: File not created', 500);
        }

        RI_VDocLinkFileRequest linkRequest = new RI_VDocLinkFileRequest(
            DEFAULT_ATTACH_KEY,
            uploadRequest.accountId,
            uploadRequest.fileType,
            uploadRequest.fileCode, 
            cabinetResponse.cabinetTitle + '-' + uploadRequest.fileType 
                + '-' + folderResponse.folderName + '-' + uploadRequest.accountName,
            DESC_ID,
            uploadRequest.notes,
            '',                     //TODO data1
            uploadRequest.policyId,
            createFileResponse.docId,
            createFileResponse.docSignature,
            folderId,
            uploadRequest.userId,   //TODO change to system user
            createFileResponse.docPath,
            uploadRequest.fileName,
            fileRoomResponse.roomId,
            cabinetResponse.cabinetId,
            uploadRequest.userId    //TODO change to username
        );
        RI_VDocFileResponse linkResponse = linkFile( linkRequest, tokenResponse.access_token);
        if (linkResponse.getStatusCode() == 200){
            Logger.saveLog();
            return linkResponse; 
        }
        Logger.saveLog();
        return new RI_VDocFileResponse('Failed to link file with Id' 
                + createFileResponse.docId , linkResponse.getStatusCode());
    }
}