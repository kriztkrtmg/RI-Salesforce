/**
 * @description       : Service class for VDoc Management
 * @author            : ArijeetC
 * @group             :
 * @last modified on  : 07-11-2024
 **/
@SuppressWarnings('PMD.ExcessiveParameterList, PMD.CognitiveComplexity')
public with sharing class RI_VDocAPIService {
    private static final String ROOT_ENDPOINT = 'https://vrdataservice.officescope.com/api';
    private static final String FILEROOM_ENDPOINT = '/filerooms/default';
    private static final String CABINET_ENDPOINT = '/cabinets?fileRoomId=';
    private static final String GET_FOLDER_ENDPOINT = '/folders/search';
    private static final String CREATE_FOLDER_ENDPOINT = '/folders/create';
    private static final String UPLOAD_FILE_ENDPOINT = '/files/upload2?cabinetId=';
    private static final String LINK_ENDPOINT = '/documents/create2';
    private static final String SEARCH_FILE_ENDPOINT = '/documents/search';
    private static final String DOWNLOAD_FILE_ENDPOINT = ''; //TODO
    private static final String DEFAULT_CABINET = 'POLICY';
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
            
            HttpResponse response = sendHttpRequest('POST',  settings.url__c
                    , null, body, ENCODED_CONTENT_TYPE);
            
            if (response.getStatusCode() == 200) {
                try{
                    RI_VDocAuthTokenResponse tokenResponse = (RI_VDocAuthTokenResponse)JSON.deserialize(
                        response.getBody(), RI_VDocAuthTokenResponse.class);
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
        HttpResponse response = sendHttpRequest(
                'GET', ROOT_ENDPOINT + FILEROOM_ENDPOINT, token, null, null);
        if (response.getStatusCode() == 200) {
            try{
                RI_VDocGetFileRoomResponse fileRoomResponse = (RI_VDocGetFileRoomResponse)
                    JSON.deserializeUntyped(response.getBody());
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
            return new RI_VDocGetFileRoomResponse('FileRoom not available', 500);
        }
    }
    
    public static RI_VDocGetCabinetResponse getCabinet(String cabinetName, String roomId, String token) {
        HttpResponse response = sendHttpRequest(
                'GET', ROOT_ENDPOINT + CABINET_ENDPOINT + roomId , token, null, null);
        if (response.getStatusCode() == 200) {
            try{
                List<RI_VDocGetCabinetResponse> responseJson = (List<RI_VDocGetCabinetResponse>) 
                        JSON.deserializeUntyped(response.getBody());             
                if (responseJson != null) {
                    for (RI_VDocGetCabinetResponse cabinetData : responseJson) {
                        if (cabinetData.cabinetTitle != null && cabinetData.cabinetTitle.equals(cabinetName)) {
                            return new RI_VDocGetCabinetResponse(cabinetData.cabinetId, cabinetData.cabinetTitle, 
                                    cabinetData.path, cabinetData.status, cabinetData.filecabinetId, SUCCESS, 200);
                        }
                    }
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
            return new RI_VDocGetCabinetResponse('Failed to get Cabinet', 500);
        }
    }
    
    public static RI_VDocFolderResponse getFolder(RI_VDocFolderRequest request, String token) {
        String body = JSON.serialize(request);
        HttpResponse response = sendHttpRequest(
            'POST', ROOT_ENDPOINT + GET_FOLDER_ENDPOINT, token, body, JSON_CONTENT_TYPE);
        if (response.getStatusCode() == 200) {
            try{
                List<RI_VDocFolderResponse> responseJson = 
                    (List<RI_VDocFolderResponse>) JSON.deserializeUntyped(response.getBody());            
                if (responseJson != null) {
                    for (RI_VDocFolderResponse folderData : responseJson) {
                        if (folderData.folderId != null && folderData.folderAlias.equals(request.folderAlias)) {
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
            return new RI_VDocFolderResponse('Failed to get Folder', 500);
        }
    }
    
    public static RI_VDocFolderResponse createFolder(RI_VDocCreateFolderRequest folderRequest, String token) {
        String body = JSON.serialize(folderRequest);
        HttpResponse httpResponse = sendHttpRequest(
            'POST', ROOT_ENDPOINT + CREATE_FOLDER_ENDPOINT, token, body, JSON_CONTENT_TYPE);
        if (httpResponse.getStatusCode() == 200) {
            try{
                RI_VDocFolderResponse response = (RI_VDocFolderResponse) 
                        JSON.deserializeUntyped(httpResponse.getBody());
                if (response != null) {                       
                    return new RI_VDocFolderResponse(response.folderId, response.folderName, response
                    .folderAlias, response.parentFolderId, response.fileRoomId, response.cabinetId,
                    response.status, SUCCESS, 200);
                }      
                Logger.error('RI_VDocAPIService: Folder not created');  
                return new RI_VDocFolderResponse('Folder not created', 500);
            }
            catch(Exception e){
                Logger.error('RI_VDocAPIService: Failed to deserialize response');
                return new RI_VDocFolderResponse('JSON deserialization error', 500);
            }
        } else {
            Logger.error('RI_VDocAPIService: Failed to create Folder. Status: '
                + httpResponse.getStatusCode() + ' ' + httpResponse.getStatus());
            return new RI_VDocFolderResponse('Failed to create Folder', 500);
        }
    }
    
    public static RI_VDocCreateFileResponse createFile(RI_VDocCreateFileRequest fileRequest, String token) {
        String body =  JSON.serialize(fileRequest);
        HttpResponse httpResponse = sendHttpRequest(
            'POST', ROOT_ENDPOINT + UPLOAD_FILE_ENDPOINT + fileRequest.cabinetId, token, body, JSON_CONTENT_TYPE);
        if (httpResponse.getStatusCode() == 200) {
            try{    
                RI_VDocCreateFileResponse response = (RI_VDocCreateFileResponse)
                    JSON.deserializeUntyped(httpResponse.getBody());
                if (response != null) {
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
            return new RI_VDocCreateFileResponse('Failed to create File', 500);
        }
    }
                                
    
    public static RI_VDocFileResponse linkFile(RI_VDocLinkFileRequest linkRequest, String token) {
        String body =  JSON.serialize(linkRequest);
        HttpResponse httpResponse = sendHttpRequest(
            'POST', ROOT_ENDPOINT + LINK_ENDPOINT, token, body, JSON_CONTENT_TYPE);
        if (httpResponse.getStatusCode() == 200) {
            return new RI_VDocFileResponse('Success fully uploaded file', 200);
        }
        else {
            Logger.error('RI_VDocAPIService: Failed to link File. Status: '
            + httpResponse.getStatusCode() + ' ' + httpResponse.getStatus());
            return new RI_VDocFileResponse('Failed to link File', 500);
        }
    }
    
    public static List<RI_VDocFileResponse> searchLinkedDocument(RI_VDocLinkFileRequest linkRequest, String token) {
        //TODO
        return null;
    }
    
    @SuppressWarnings('PMD.CognitiveComplexity')
    public static RI_VDocFileResponse uploadFile(RI_VDocUploadFileRequest uploadRequest) {
        
        RI_VDocAuthTokenResponse tokenResponse = getToken();
        if (tokenResponse.accessToken == null){
            return new RI_VDocFileResponse('RI_VDocAPIService: Token not available', 500);
        }

        RI_VDocGetFileRoomResponse fileRoomResponse = getFileRoom(tokenResponse.accessToken);
        if(fileRoomResponse.roomId == null){
            return new RI_VDocFileResponse('RI_VDocAPIService: FileRoom not available', 500);
        }

        RI_VDocGetCabinetResponse cabinetResponse =  getCabinet(DEFAULT_CABINET, fileRoomResponse.roomId , tokenResponse.accessToken);
        if(cabinetResponse.cabinetId ==null){
            return new RI_VDocFileResponse('RI_VDocAPIService: Cabinet not available', 500);
        }

        String folderId;
        RI_VDocFolderRequest getFolderRequest = new RI_VDocFolderRequest(uploadRequest.policyId
                , fileRoomResponse.roomId, cabinetResponse.cabinetId);
        RI_VDocFolderResponse folderResponse = getFolder(getFolderRequest, tokenResponse.accessToken);

        if(folderResponse.getStatusCode() == 200 && folderResponse.folderId != null){
            folderId = folderResponse.folderId;
        } else if(folderResponse.getStatusCode() == 400){
            RI_VDocCreateFolderRequest createFolderRequest = 
                new RI_VDocCreateFolderRequest(uploadRequest.policyName, uploadRequest.policyId
                    , null, fileRoomResponse.roomId, cabinetResponse.cabinetId);
            RI_VDocFolderResponse createFolderResponse = createFolder(createFolderRequest, tokenResponse.accessToken);
            folderId = createFolderResponse.folderId;
        }
        else {
            return new RI_VDocFileResponse('RI_VDocAPIService: Folder not available', 500);
        }

        RI_VDocCreateFileRequest createFileRequest = new RI_VDocCreateFileRequest(cabinetResponse.cabinetId
            , EncodingUtil.base64Decode(uploadRequest.file));
        RI_VDocCreateFileResponse createFileResponse = createFile(createFileRequest, tokenResponse.accessToken);
        if(createFileResponse.getStatusCode() != 200 || createFileResponse.docId == null){
            return new RI_VDocFileResponse('RI_VDocAPIService: File not created', 500);
        }

        RI_VDocLinkFileRequest linkRequest = new RI_VDocLinkFileRequest(
            DEFAULT_ATTACH_KEY,
            uploadRequest.accountId,
            uploadRequest.fileType,
            uploadRequest.fileCode, 
            cabinetResponse.cabinetTitle + '-' + folderResponse.folderName + '-' + uploadRequest.accountName,
            DESC_ID,
            uploadRequest.notes,
            '',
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
        RI_VDocFileResponse linkResponse = linkFile( linkRequest, tokenResponse.accessToken);
        if (linkResponse.getStatusCode() == 200){
            return new RI_VDocFileResponse('Success fully uploaded file', 200);
        }
        return new RI_VDocFileResponse('Failed to link file with Id' + createFileResponse.docId , 500);
    }
    
    @SuppressWarnings('PMD.ApexSuggestUsingNamedCred')
    private static HttpResponse sendHttpRequest(String method
        , String url
        , String token
        , String body
    , String contentType) {
        HttpRequest httpRequest = new HttpRequest();
        httpRequest.setEndpoint(url);
        httpRequest.setMethod(method.toUpperCase()); // Convert to uppercase for consistency
        
        // Add Bearer token authorization header
        if (token != null){
            httpRequest.setHeader('Authorization', 'Bearer ' + token);
        }
        
        // Set body if provided
        if (body != null) {
            httpRequest.setBody(body);
            httpRequest.setHeader('Content-Type', contentType); 
        }
        
        Http http = new Http();
        return http.send(httpRequest);
    }
}