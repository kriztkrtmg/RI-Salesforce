/**
 * @description       : Service class for VDoc HTTP Utility
 * @author            : ArijeetC
 * @group             :
 * @last modified on  : 07-12-2024
 **/
@SuppressWarnings('PMD.ExcessiveParameterList')
public with sharing class RI_VDocHTTPUtilService {
    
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
}