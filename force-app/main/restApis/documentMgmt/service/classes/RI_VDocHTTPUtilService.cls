/**
 * @description       : Service class for VDoc HTTP Utility
 * @author            : ArijeetC
 * @group             :
 * @last modified on  : 07-16-2024
 **/
@SuppressWarnings('PMD.ExcessiveParameterList')
public with sharing class RI_VDocHTTPUtilService {

    public static final String ENCODED_CONTENT_TYPE = 'application/x-www-form-urlencoded';
    public static final String SUCCESS = 'Success';
    
    @SuppressWarnings('PMD.ApexSuggestUsingNamedCred')
    public static HttpResponse sendHttpRequest(
          String method
        , String url
        , String token
        , String body
        , String fileBlob
        , String fileName
        , String contentType) {
        HttpRequest httpRequest = new HttpRequest();
        httpRequest.setEndpoint(url);
        httpRequest.setMethod(method.toUpperCase()); // Convert to uppercase for consistency
        
        // Add Bearer token authorization header
        if (token != null){
            httpRequest.setHeader('Authorization', 'Bearer ' + token);
        }
        
        // for requests with JSON body
        if (body != null) {
            httpRequest.setBody(body);
            httpRequest.setHeader('Content-Type', contentType); 
        }

        // for requests with multipart data
        if (fileBlob != null) {
            String boundary = generateBoundary();
            String header = '--' + boundary + '\r\nContent-Disposition: form-data; name="file"; filename="' 
                            + fileName + '"\r\nContent-Type: application/octet-stream\r\n\r\n';
            String footer = '\r\n--' + boundary + '--';
        
            Blob bodyBlob = Blob.valueOf(header);
            bodyBlob = Blob.valueOf(bodyBlob.toString() + fileBlob);
            bodyBlob = Blob.valueOf(bodyBlob.toString() + footer);
            
            httpRequest.setBodyAsBlob(bodyBlob);
            httpRequest.setHeader('Content-Type', 'multipart/form-data; boundary=' + boundary);
        }
        
        Http http = new Http();
        return http.send(httpRequest);
    }

    public static void setResponse(Object response, Integer statusCode){
        RestContext.response.responseBody = Blob.valueOf(JSON.serialize(response, true));
        RestContext.response.statusCode = statusCode;
    }

    private static String generateBoundary() {
        return '---------------------------' + String.valueOf(DateTime.now().getTime());
    }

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
}