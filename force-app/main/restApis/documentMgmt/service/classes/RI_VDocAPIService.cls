/**
 * @description       : Service class for VDoc Management
 * @author            : ArijeetC
 * @group             :
 * @last modified on  : 07-29-2024
 **/
@SuppressWarnings('PMD.ExcessiveParameterList, PMD.CognitiveComplexity, PMD.ApexSuggestUsingNamedCred')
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
    private static final String GET_GENCODE_ENDPOINT = '/descriptions/template';
    private static final String DOWNLOAD_FILE_ENDPOINT = '/files/download?docId=';
    private static final String DEFAULT_CABINET = 'Policy';
    private static final String DEFAULT_TYPE = 'POLICY';
    private static final String DEFAULT_ATTACH_KEY = 'A';
    private static final String DESC_ID = '00000000-0000-0000-0000-000000000000';
    private static final String JSON_CONTENT_TYPE = 'application/json';

    private static RI_VDocGetFileRoomResponse getFileRoom(String token) {
        HttpResponse response = RI_VDocHTTPUtilService.sendHttpRequest(
            'GET',
            DOC_ROOT_ENDPOINT + FILEROOM_ENDPOINT,
            token,
            null,
            null,
            null,
            null
        );
        if (response.getStatusCode() == 200) {
            try {
                RI_VDocGetFileRoomResponse fileRoomResponse = (RI_VDocGetFileRoomResponse) JSON.deserialize(
                    response.getBody(),
                    RI_VDocGetFileRoomResponse.class
                );
                Logger.info('RI_VDocAPIService: Got fileRoom: ' + fileRoomResponse.roomId);
                fileRoomResponse.setMessage(RI_VDocHTTPUtilService.SUCCESS);
                fileRoomResponse.setStatusCode(200);
                return fileRoomResponse;
            } catch (Exception e) {
                Logger.error('Failed to deserialize response');
                return new RI_VDocGetFileRoomResponse('JSON deserialization error', 500);
            }
        } else {
            Logger.error('Failed to get fileRoom. Status: ' + response.getStatusCode() + ' ' + response.getStatus());
            return new RI_VDocGetFileRoomResponse('FileRoom not available', response.getStatusCode());
        }
    }

    private static RI_VDocGetCabinetResponse getCabinet(String cabinetName, String roomId, String token) {
        String cabinet;
        if (cabinetName != null || cabinetName != '') {
            cabinet = cabinetName;
        } else {
            cabinet = DEFAULT_CABINET;
        }
        HttpResponse response = RI_VDocHTTPUtilService.sendHttpRequest(
            'GET',
            DOC_ROOT_ENDPOINT + CABINET_ENDPOINT + cabinet,
            token,
            null,
            null,
            null,
            null
        );
        if (response.getStatusCode() == 200) {
            try {
                RI_VDocGetCabinetResponse responseJson = (RI_VDocGetCabinetResponse) JSON.deserialize(
                    response.getBody(),
                    RI_VDocGetCabinetResponse.class
                );
                if (
                    responseJson != null &&
                    responseJson.cabinetTitle != null &&
                    responseJson.cabinetTitle.equals(cabinet)
                ) {
                    Logger.info('RI_VDocAPIService: Got cabinet: ' + responseJson.cabinetId);
                    return new RI_VDocGetCabinetResponse(
                        responseJson.cabinetId,
                        responseJson.cabinetTitle,
                        responseJson.path,
                        responseJson.status,
                        responseJson.filecabinetId,
                        RI_VDocHTTPUtilService.SUCCESS,
                        200
                    );
                }
                Logger.error('RI_VDocAPIService: Cabinet not available');
                return new RI_VDocGetCabinetResponse('Cabinet not available', 400);
            } catch (Exception e) {
                Logger.error('RI_VDocAPIService: Failed to deserialize response');
                return new RI_VDocGetCabinetResponse('JSON deserialization error', 500);
            }
        } else {
            Logger.error(
                'RI_VDocAPIService: Failed to get Cabinet. Status: ' +
                    response.getStatusCode() +
                    ' ' +
                    response.getStatus()
            );
            return new RI_VDocGetCabinetResponse('Failed to get Cabinet', response.getStatusCode());
        }
    }

    private static RI_VDocFolderResponse getFolder(RI_VDocFolderRequest request, String token) {
        String body = request.toCapitalizedJson();
        HttpResponse response = RI_VDocHTTPUtilService.sendHttpRequest(
            'POST',
            DOC_ROOT_ENDPOINT + GET_FOLDER_ENDPOINT,
            token,
            body,
            null,
            null,
            JSON_CONTENT_TYPE
        );
        if (response.getStatusCode() == 200) {
            try {
                List<RI_VDocFolderResponse> responseJson = (List<RI_VDocFolderResponse>) JSON.deserialize(
                    response.getBody(),
                    List<RI_VDocFolderResponse>.class
                );
                if (responseJson != null) {
                    for (RI_VDocFolderResponse folderData : responseJson) {
                        if (folderData.folderId != null && folderData.folderAlias.equals(request.folderAlias)) {
                            Logger.info('RI_VDocAPIService: Got Folder: ' + folderData.folderId);
                            return new RI_VDocFolderResponse(
                                folderData.folderId,
                                folderData.folderName,
                                folderData.folderAlias,
                                folderData.parentFolderId,
                                folderData.fileRoomId,
                                folderData.cabinetId,
                                folderData.status,
                                RI_VDocHTTPUtilService.SUCCESS,
                                200
                            );
                        }
                    }
                }
                Logger.error('RI_VDocAPIService: Folder not available');
                return new RI_VDocFolderResponse('Folder not available', 400);
            } catch (Exception e) {
                Logger.error('RI_VDocAPIService: Failed to deserialize response');
                return new RI_VDocFolderResponse('JSON deserialization error', 500);
            }
        } else {
            Logger.error(
                'RI_VDocAPIService: Failed to get Folder. Status: ' +
                    response.getStatusCode() +
                    ' ' +
                    response.getStatus()
            );
            return new RI_VDocFolderResponse('Failed to get Folder', response.getStatusCode());
        }
    }

    private static RI_VDocFolderResponse createFolder(RI_VDocCreateFolderRequest folderRequest, String token) {
        String body = JSON.serialize(folderRequest);
        HttpResponse httpResponse = RI_VDocHTTPUtilService.sendHttpRequest(
            'POST',
            DOC_ROOT_ENDPOINT + CREATE_FOLDER_ENDPOINT,
            token,
            body,
            null,
            null,
            JSON_CONTENT_TYPE
        );
        if (httpResponse.getStatusCode() == 200) {
            try {
                RI_VDocFolderResponse response = (RI_VDocFolderResponse) JSON.deserialize(
                    httpResponse.getBody(),
                    RI_VDocFolderResponse.class
                );
                if (response != null) {
                    Logger.info('RI_VDocAPIService: Got folder: ' + response.folderId);
                    return new RI_VDocFolderResponse(
                        response.folderId,
                        response.folderName,
                        response.folderAlias,
                        response.parentFolderId,
                        response.fileRoomId,
                        response.cabinetId,
                        response.status,
                        RI_VDocHTTPUtilService.SUCCESS,
                        200
                    );
                }
                Logger.error('RI_VDocAPIService: Folder not created');
                return new RI_VDocFolderResponse('Folder not created', httpResponse.getStatusCode());
            } catch (Exception e) {
                Logger.error('RI_VDocAPIService: Failed to deserialize response');
                return new RI_VDocFolderResponse('JSON deserialization error', 500);
            }
        } else {
            Logger.error(
                'RI_VDocAPIService: Failed to create Folder. Status: ' +
                    httpResponse.getStatusCode() +
                    ' ' +
                    httpResponse.getStatus()
            );
            return new RI_VDocFolderResponse('Failed to create Folder', httpResponse.getStatusCode());
        }
    }

    private static RI_VDocCreateFileResponse createFile(RI_VDocCreateFileRequest fileRequest, String token) {
        HttpResponse httpResponse = RI_VDocHTTPUtilService.sendHttpRequest(
            'POST',
            FILE_ROOT_ENDPOINT + UPLOAD_FILE_ENDPOINT + fileRequest.cabinetId,
            token,
            null,
            fileRequest.file,
            fileRequest.fileName,
            null
        );
        if (httpResponse.getStatusCode() == 200) {
            try {
                RI_VDocCreateFileResponse response = (RI_VDocCreateFileResponse) JSON.deserialize(
                    httpResponse.getBody(),
                    RI_VDocCreateFileResponse.class
                );
                if (response != null) {
                    Logger.info('RI_VDocAPIService: Created File: ' + response.docId);
                    return new RI_VDocCreateFileResponse(
                        response.status,
                        response.docId,
                        response.docPath,
                        response.docSignature,
                        response.encryptedFileSize,
                        RI_VDocHTTPUtilService.SUCCESS,
                        200
                    );
                }
                Logger.error('RI_VDocAPIService: File not created');
                return new RI_VDocCreateFileResponse('File not created', 500);
            } catch (Exception e) {
                Logger.error('RI_VDocAPIService: Failed to deserialize response');
                return new RI_VDocCreateFileResponse('JSON deserialization error', 500);
            }
        } else {
            Logger.error(
                'Failed to create File. Status: ' + httpResponse.getStatusCode() + ' ' + httpResponse.getStatus()
            );
            return new RI_VDocCreateFileResponse('Failed to create File', httpResponse.getStatusCode());
        }
    }

    private static RI_VDocFileResponse linkFile(RI_VDocLinkFileRequest linkRequest, String token) {
        String body = JSON.serialize(linkRequest);
        HttpResponse httpResponse = RI_VDocHTTPUtilService.sendHttpRequest(
            'POST',
            DOC_ROOT_ENDPOINT + LINK_ENDPOINT,
            token,
            body,
            null,
            null,
            JSON_CONTENT_TYPE
        );
        if (httpResponse.getStatusCode() == 200) {
            RI_VDocFileResponse response = (RI_VDocFileResponse) JSON.deserialize(
                httpResponse.getBody(),
                RI_VDocFileResponse.class
            );
            response.setMessage('Success fully uploaded file');
            response.setStatusCode(200);
            return response;
        } else {
            Logger.error(
                'RI_VDocAPIService: Failed to link File. Status: ' +
                    httpResponse.getStatusCode() +
                    ' ' +
                    httpResponse.getStatus()
            );
            return new RI_VDocFileResponse('Failed to link File', httpResponse.getStatusCode());
        }
    }

    public static RI_VDocFileSearchResponse searchLinkedDocument(RI_VDocSearchRequest searchRequest) {
        RI_VDocAuthTokenResponse tokenResponse = RI_VDocHTTPUtilService.getToken();
        if (tokenResponse.access_token == null) {
            return new RI_VDocFileSearchResponse('Token not available', 500);
        }
        String body = JSON.serialize(searchRequest, true);
        HttpResponse httpResponse = RI_VDocHTTPUtilService.sendHttpRequest(
            'POST',
            DOC_ROOT_ENDPOINT + SEARCH_FILE_ENDPOINT,
            tokenResponse.access_token,
            body,
            null,
            null,
            JSON_CONTENT_TYPE
        );

        if (httpResponse.getStatusCode() == 200) {
            try {
                List<RI_VDocFileResponse> response = (List<RI_VDocFileResponse>) JSON.deserialize(
                    httpResponse.getBody(),
                    List<RI_VDocFileResponse>.class
                );
                if (response != null && !response.isEmpty()) {
                    List<RI_VDocFileResponse> filteredDocs = new List<RI_VDocFileResponse>();
                    for (RI_VDocFileResponse doc : response) {
                        if (
                            (searchRequest.Data1 != null &&
                            doc.data1 == searchRequest.Data1) ||
                            (searchRequest.AttachClientId != null &&
                            doc.attachClientId == searchRequest.AttachClientId) ||
                            (searchRequest.Data2 != null &&
                            doc.data2 == searchRequest.Data2) ||
                            (searchRequest.Data3 != null &&
                            doc.data3 == searchRequest.Data3) ||
                            (searchRequest.Data4 != null &&
                            doc.data4 == searchRequest.Data4) ||
                            (searchRequest.Data5 != null &&
                            doc.data5 == searchRequest.Data5) ||
                            (searchRequest.Data7 != null &&
                            doc.data7 == searchRequest.Data7) ||
                            (searchRequest.Data11 != null &&
                            doc.data11 == searchRequest.Data11) ||
                            (searchRequest.Data12 != null &&
                            doc.data12 == searchRequest.Data12)
                        ) {
                            filteredDocs.add(doc);
                        }
                    }
                    if (filteredDocs != null && !filteredDocs.isEmpty()) {
                        Logger.info('RI_VDocAPIService: Found linked documents: ' + filteredDocs.size());
                        return new RI_VDocFileSearchResponse(filteredDocs, RI_VDocHTTPUtilService.SUCCESS, 200);
                    }
                }
                Logger.error('RI_VDocAPIService: No data found');
                return new RI_VDocFileSearchResponse('No data found', 400);
            } catch (Exception e) {
                Logger.error('RI_VDocAPIService: Failed to deserialize response');
                return new RI_VDocFileSearchResponse('Failed to deserialize response', 500);
            }
        } else {
            Logger.error(
                'RI_VDocAPIService: Failed to search linked documents. Status: ' +
                    httpResponse.getStatusCode() +
                    ' ' +
                    httpResponse.getStatus()
            );
            return new RI_VDocFileSearchResponse('Failed to search linked documents', httpResponse.getStatusCode());
        }
    }

    public static List<RI_SynergyDocumentSearchResponseDto> searchDocuments(RI_VDocSearchRequestDto searchRequest) {
        String bearerToken = RI_SynergyHttpService.getToken();
        if (bearerToken == null) {
            Logger.error('Failed to generate synergy token before searching file');
            throw new RI_SynergyException('Authentication failed to proceed');
        }

        String body = JSON.serialize(searchRequest);

        HttpResponse httpResponse = RI_SynergyHttpService.sendHttpRequest(
            'POST',
            RI_SynergyHttpService.getSynergyVDocsBaseUrl() + '/search',
            bearerToken,
            body,
            JSON_CONTENT_TYPE
        );

        if (httpResponse.getStatusCode() == 200) {
            try {
                List<RI_SynergyDocumentSearchResponseDto> response = (List<RI_SynergyDocumentSearchResponseDto>) JSON.deserialize(
                    httpResponse.getBody(),
                    List<RI_SynergyDocumentSearchResponseDto>.class
                );

                return response;
            } catch (Exception e) {
                Logger.error('RI_VDocAPIService: Failed to deserialize response' + e);
                //throw new RI_SynergyException('Failed to deserialize response');
                return new List<RI_SynergyDocumentSearchResponseDto>();
            }
        } else {
            Logger.error(
                'RI_VDocAPIService: Failed to search linked documents. Status: ' +
                    httpResponse.getStatusCode() +
                    ' ' +
                    httpResponse.getStatus()
            );
            //throw new RI_SynergyException('Failed to search linked documents');
            return new List<RI_SynergyDocumentSearchResponseDto>();
        }
    }

    @AuraEnabled
    public static RI_VDocFileResponse deleteDocument(String docId) {
        String bearerToken = RI_SynergyHttpService.getToken();
        if (bearerToken == null) {
            Logger.error('Failed to generate synergy token before searching file');
            throw new RI_SynergyException('Authentication failed to proceed');
        }

        HttpResponse httpResponse = RI_SynergyHttpService.sendHttpRequest(
            'DELETE',
            RI_SynergyHttpService.getSynergyVDocsBaseUrl() + '/delete?docId=' + docId,
            bearerToken,
            null,
            JSON_CONTENT_TYPE
        );

        if (httpResponse.getStatusCode() == 200) {
            try {
                RI_VDocFileResponse response = (RI_VDocFileResponse) JSON.deserialize(
                    httpResponse.getBody(),
                    RI_VDocFileResponse.class
                );
                response.docId = docId;
                return response;
            } catch (Exception e) {
                Logger.error('RI_VDocAPIService: Failed to deserialize response' + e);
                return new RI_VDocFileResponse('Failed to delete file ' + e.getMessage(), 500);
            }
        } else {
            Logger.error(
                'RI_VDocAPIService: Failed to delete file. Status:' +
                    httpResponse.getStatusCode() +
                    ' ' +
                    httpResponse.getStatus()
            );
            return new RI_VDocFileResponse('Failed to delete file', httpResponse.getStatusCode());
        }
    }

    @AuraEnabled
    public static RI_VDocDownloadFileResponse downloadDocument(String docId) {
        RI_VDocAuthTokenResponse tokenResponse = RI_VDocHTTPUtilService.getToken();
        if (tokenResponse.access_token == null) {
            return new RI_VDocDownloadFileResponse('Token not available', 500);
        }
        String url = FILE_ROOT_ENDPOINT + DOWNLOAD_FILE_ENDPOINT + docId;
        HttpResponse httpResponse = RI_VDocHTTPUtilService.sendHttpRequest(
            'GET',
            url,
            tokenResponse.access_token,
            null,
            null,
            null,
            null
        );
        if (httpResponse.getStatusCode() == 200) {
            return new RI_VDocDownloadFileResponse(httpResponse.getBody(), RI_VDocHTTPUtilService.SUCCESS, 200);
        } else {
            Logger.error(
                'RI_VDocAPIService: Failed to download file. Status:' +
                    httpResponse.getStatusCode() +
                    ' ' +
                    httpResponse.getStatus()
            );
            return new RI_VDocDownloadFileResponse('Failed to download file', httpResponse.getStatusCode());
        }
    }

    @AuraEnabled
    public static RI_VDocDownloadFileResponse parseGzipEncodeData(String docId) {
        RI_VDocAuthTokenResponse tokenResponse = RI_VDocHTTPUtilService.getToken();
        //tokenResponse.access_token = '8HW_iz5e4xplGRpELVnjTObg0X5F-UsRA6dMtCkJaPIbSHHivq4LbM2Yx-vruc-jp69bW_Cj2R5q6CDvgUBAm_bkbHHXort5aqXcphLRZYsQbITbDeR4n_ibY8trfOu9wj2Rby7D67Lawb2buLd3OXJP1XngtGCCwuLowcSf_wTpwr381uZzf8AG5aoOXZyg-sbrJDCJddk-EORikpgbq-TUJmrcNZJ3S3N_Vn-B6eQRUSQlXE0UfP5znbIxE5ME8mh9i9Tmn1_T3B08BtaSUnTLr60fQTdLzZ-buUs-ubXcoCXD';

        if (tokenResponse.access_token == null) {
            return new RI_VDocDownloadFileResponse('Token not available', 500);
        }
        String url = FILE_ROOT_ENDPOINT + DOWNLOAD_FILE_ENDPOINT + docId;

        RI_DecodePayload payload = new RI_DecodePayload(url, tokenResponse.access_token);

        HttpRequest req = new HttpRequest();
        req.setEndpoint('https://api.renegadeinsurance.com/precis/public/api/v1/decode');
        req.setMethod('POST');
        req.setHeader('Content-Type', 'application/json');
        req.setHeader('Content-Encoding', 'gzip');
        req.setBody(JSON.serialize(payload));

        Http http = new Http();
        HttpResponse res = http.send(req);

        Logger.info('The encoded data is :' + res.getBody());
        if (res.getStatusCode() == 200) {
            return new RI_VDocDownloadFileResponse(res.getBody(), RI_VDocHTTPUtilService.SUCCESS, 200);
        } else {
            Logger.error(
                'RI_VDocAPIService.parseGzipEncodeData(): Failed to download file. /precis/public/api/v1/decode Status:' +
                    res.getStatusCode() +
                    ' ' +
                    res.getBody()
            );
            return new RI_VDocDownloadFileResponse('Failed to download file', res.getStatusCode());
        }
    }

    @SuppressWarnings('PMD.CognitiveComplexity, PMD.OneDeclarationPerLine')
    public static RI_VDocFileResponse uploadFile(RI_VDocUploadFileRequest uploadRequest) {
        RI_VDocAuthTokenResponse tokenResponse = RI_VDocHTTPUtilService.getToken();
        if (tokenResponse.access_token == null) {
            return new RI_VDocFileResponse('Token not available', 500);
        }

        RI_VDocGetFileRoomResponse fileRoomResponse = getFileRoom(tokenResponse.access_token);
        if (fileRoomResponse.roomId == null) {
            return new RI_VDocFileResponse('FileRoom not available', 500);
        }
        RI_VDocGetCabinetResponse cabinetResponse = getCabinet(
            uploadRequest.cabinetId,
            fileRoomResponse.roomId,
            tokenResponse.access_token
        );
        if (cabinetResponse.cabinetId == null) {
            return new RI_VDocFileResponse('Cabinet not available', 500);
        }

        String folderId, folderAlias, folderName;
        if (uploadRequest.accountId != null) {
            folderAlias = uploadRequest.accountId;
            folderName = uploadRequest.accountName;
        } else {
            Logger.error('RI_VDocAPIService: Invalid request without folder details');
            return new RI_VDocFileResponse('Invalid Request without AccountID', 400);
        }
        if (uploadRequest.policyId != null) {
            folderAlias = uploadRequest.policyId;
            folderName = uploadRequest.policyName;
        }
        RI_VDocFolderRequest getFolderRequest = new RI_VDocFolderRequest(
            folderAlias,
            folderName,
            cabinetResponse.cabinetId
        );
        RI_VDocFolderResponse folderResponse = getFolder(getFolderRequest, tokenResponse.access_token);

        if (folderResponse.getStatusCode() == 200 && folderResponse.folderId != null) {
            folderId = folderResponse.folderId;
        } else if (
            folderResponse.getStatusCode() == 400 ||
            folderResponse.getStatusCode() == 404 ||
            folderResponse.getStatusCode() == 204
        ) {
            RI_VDocCreateFolderRequest createFolderRequest = new RI_VDocCreateFolderRequest(
                folderName,
                folderAlias,
                null,
                fileRoomResponse.roomId,
                cabinetResponse.cabinetId
            );
            RI_VDocFolderResponse createFolderResponse = createFolder(createFolderRequest, tokenResponse.access_token);
            if (createFolderResponse.getStatusCode() == 200 && createFolderResponse.folderId != null) {
                folderId = createFolderResponse.folderId;
            } else {
                return new RI_VDocFileResponse('Folder not created', createFolderResponse.getStatusCode());
            }
        } else {
            return new RI_VDocFileResponse('Folder not available', folderResponse.getStatusCode());
        }

        RI_VDocCreateFileRequest createFileRequest = new RI_VDocCreateFileRequest(
            cabinetResponse.cabinetId,
            uploadRequest.file,
            uploadRequest.fileName
        );
        RI_VDocCreateFileResponse createFileResponse = createFile(createFileRequest, tokenResponse.access_token);
        if (createFileResponse.getStatusCode() != 200 || createFileResponse.docId == null) {
            return new RI_VDocFileResponse('File not created', 500);
        }
        /*
			RI_VDocLinkFileRequest(
				String attachKey,
				String attachClientId,
				String genCode,
				String custCode,
				String description,
				String descripId,
				String notes,
				String data1, // Account
				String data2, //Policy
				String data3, //Claim
				String data4, //Task
				String data5, //Contact
				String data7, //Agency
				String data11, // Outreach
				String docId,
				String docSignature,
				String folderId,
				String addWho,
				String path,
				String fileName,
				String fileRoomId,
				String cabinetId,
				String custDesUserName,
				String keywords
			) 
		*/
        RI_VDocLinkFileRequest linkRequest = new RI_VDocLinkFileRequest(
            DEFAULT_ATTACH_KEY,
            uploadRequest.accountId,
            uploadRequest.fileCode,
            uploadRequest.fileTypeDesc,
            uploadRequest.fileDesc,
            DESC_ID,
            uploadRequest.notes,
            uploadRequest.accountId,
            uploadRequest.policyId,
            uploadRequest.claimId,
            uploadRequest.taskId,
            uploadRequest.contactId,
            uploadRequest.agencyId,
            uploadRequest.docOutreachId,
            createFileResponse.docId,
            createFileResponse.docSignature,
            folderId,
            uploadRequest.addWho,
            createFileResponse.docPath,
            uploadRequest.fileName,
            fileRoomResponse.roomId,
            cabinetResponse.cabinetId,
            uploadRequest.userId,
            uploadRequest.keywords
        );
        RI_VDocFileResponse linkResponse = linkFile(linkRequest, tokenResponse.access_token);
        if (linkResponse.getStatusCode() == 200) {
            Logger.saveLog();
            return linkResponse;
        }
        Logger.saveLog();
        return new RI_VDocFileResponse(
            'Failed to link file with Id' + createFileResponse.docId,
            linkResponse.getStatusCode()
        );
    }

    @AuraEnabled(cacheable=true)
    public static RI_VDocGenCodeMapResponse getGenCode() {
        RI_VDocAuthTokenResponse tokenResponse = RI_VDocHTTPUtilService.getToken();
        if (tokenResponse.access_token == null) {
            return new RI_VDocGenCodeMapResponse('Token not available', 500);
        }

        Map<String, String> codeDescriptionMap = new Map<String, String>();
        HttpResponse httpResponse = RI_VDocHTTPUtilService.sendHttpRequest(
            'GET',
            DOC_ROOT_ENDPOINT + GET_GENCODE_ENDPOINT,
            tokenResponse.access_token,
            null,
            null,
            null,
            null
        );

        if (httpResponse.getStatusCode() == 200 && httpResponse.getBody() != null) {
            List<RI_VDocGetGenCodeResponse> responseList = (List<RI_VDocGetGenCodeResponse>) JSON.deserialize(
                httpResponse.getBody(),
                List<RI_VDocGetGenCodeResponse>.class
            );
            if (responseList != null && !responseList.isEmpty()) {
                for (RI_VDocGetGenCodeResponse item : responseList) {
                    codeDescriptionMap.put(item.code, item.description);
                }
                Cache.OrgPartition orgPart = new Cache.OrgPartition('local.vdocsdocumentoptions');
                if (orgPart != null) {
                    orgPart.put('codes', codeDescriptionMap);
                }
                return new RI_VDocGenCodeMapResponse(codeDescriptionMap, RI_VDocHTTPUtilService.SUCCESS, 200);
            } else {
                Logger.error(
                    'RI_VDocAPIService: No GenCodes found' +
                        httpResponse.getStatusCode() +
                        ' ' +
                        httpResponse.getStatus()
                );
                return new RI_VDocGenCodeMapResponse('No GenCodes found', 204);
            }
        } else {
            Logger.error(
                'RI_VDocAPIService: Failed to get gen code. Status: ' +
                    httpResponse.getStatusCode() +
                    ' ' +
                    httpResponse.getStatus()
            );
            return new RI_VDocGenCodeMapResponse('Failed to get GenCodes', 500);
        }
    }

    public static Map<String, String> getDocumentTypeOptionsFromCache() {
        Cache.OrgPartition orgPart = new Cache.OrgPartition('local.vdocsdocumentoptions');
        if (orgPart != null) {
            return (Map<String, String>) orgPart.get('codes');
        }
        return new Map<String, String>();
    }
}
