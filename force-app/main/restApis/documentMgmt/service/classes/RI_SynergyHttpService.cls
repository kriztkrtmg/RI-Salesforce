/**
 * @description       : Service class for Synerfy HTTP utilitu
 * @author            : Tridev Rai
 * @group             :
 * @last modified on  : 09-09-2024
 **/
@SuppressWarnings('PMD.ExcessiveParameterList')
public with sharing class RI_SynergyHttpService {
    public static final String APPLICATION_JSON_TYPE = 'application/json';
    public static final String ERROR_MESSAGE = 'Token could not be generated';

    public static String getToken() {
        RI_Synergy_Creds__c settings = RI_Synergy_Creds__c.getOrgDefaults();
        if (null == settings) {
            Logger.error('RI_SynergyHttpService: Failed to get RI_Synergy_Creds__c custom settings to generate token');
            throw new AuraHandledException(ERROR_MESSAGE);
        }

        JSONGenerator gen = JSON.createGenerator(true);
        gen.writeStartObject();
        gen.writeStringField('username', settings.username__c);
        gen.writeStringField('password', settings.password__c);
        gen.writeEndObject();
        String body = gen.getAsString();

        HttpResponse response = sendHttpRequest('POST', settings.url__c, null, body, APPLICATION_JSON_TYPE);

        if (response.getStatusCode() == 200 && response.getBody() != null) {
            try {
                SynergyAuthResponse tokenResponse = (SynergyAuthResponse) JSON.deserialize(
                    response.getBody(),
                    SynergyAuthResponse.class
                );
                Logger.info('RI_SynergyHttpService: Received token');
                return tokenResponse.accessToken;
            } catch (Exception e) {
                Logger.error('RI_SynergyHttpService: Failed to deserialize response');
            }
        } else {
            Logger.error(
                'RI_SynergyHttpService: Failed to get token. Status: ' +
                    response.getStatusCode() +
                    ' ' +
                    response.getStatus()
            );
        }
        throw new AuraHandledException(ERROR_MESSAGE);
    }

    @SuppressWarnings('PMD.ApexSuggestUsingNamedCred')
    public static HttpResponse sendHttpRequest(
        String method,
        String url,
        String token,
        String body,
        String contentType
    ) {
        HttpRequest httpRequest = new HttpRequest();
        httpRequest.setEndpoint(url);
        httpRequest.setMethod(method.toUpperCase()); // Convert to uppercase for consistency

        // Add Bearer token authorization header
        if (token != null) {
            httpRequest.setHeader('Authorization', 'Bearer ' + token);
        }

        // for requests with JSON body
        if (body != null) {
            httpRequest.setBody(body);
            httpRequest.setHeader('Content-Type', contentType);
        }

        Http http = new Http();
        return http.send(httpRequest);
    }

    public class SynergyAuthResponse {
        public String accessToken;
        public String accessUrl;
    }

    @AuraEnabled
    public static String getSynergyVDocsBaseUrl() {
        try {
            Renegade_Org_Settings__c settings = Renegade_Org_Settings__c.getOrgDefaults();
            if (settings != null) {
                return settings.Renegade_Base_URL__c + '/synergy/api/v1/vdocs/file';
            }
            throw new AuraHandledException('Failed to get Renegade Org wise Custom Settings');
        } catch (Exception e) {
            System.debug('Error Creating Synergy Upload URL: ' + e.getMessage());
            throw e;
        }
    }
}
