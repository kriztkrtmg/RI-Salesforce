/**
 * Performs the actual HTTP callout to Auth0's /oauth/token endpoint to mint a
 * fresh access token using the client_credentials grant.
 *
 * Driven entirely by a Service_API_Setting__mdt row, so adding a new service is
 * a CMT row + an EC/NC pair — no Apex change here.
 *
 * Body uses the {!$Credential.<EC>.<param>} merge field, which Salesforce
 * resolves at callout time using the EC's encrypted secrets — secrets never
 * touch Apex memory.
 */
public without sharing class RI_Auth0MintHelper {
    private static final String OAUTH_PATH = '/oauth/token';
    private static final String GRANT_TYPE = 'client_credentials';
    private static final String CONTENT_TYPE = 'application/x-www-form-urlencoded';

    public static RI_Auth0TokenDTO mint(Service_API_Setting__mdt cfg) {
        validateConfig(cfg);

        HttpRequest req = new HttpRequest();
        req.setEndpoint('callout:' + cfg.Named_Credential_Name__c + OAUTH_PATH);
        req.setMethod('POST');
        req.setHeader('Content-Type', CONTENT_TYPE);
        req.setBody(buildBody(cfg));
        req.setTimeout(30000);

        HttpResponse res = new Http().send(req);
        if (res.getStatusCode() != 200) {
            throw new RI_Auth0Exception(
                'Auth0 mint failed for ' + cfg.DeveloperName +
                ': HTTP ' + res.getStatusCode() + ' — ' + res.getBody()
            );
        }
        return parseResponse(res.getBody());
    }

    private static void validateConfig(Service_API_Setting__mdt cfg) {
        if (cfg == null) {
            throw new RI_Auth0Exception('Service_API_Setting__mdt is null');
        }
        if (
            String.isBlank(cfg.Named_Credential_Name__c) ||
            String.isBlank(cfg.External_Credential_Name__c) ||
            String.isBlank(cfg.Audience__c)
        ) {
            throw new RI_Auth0Exception(
                'Service_API_Setting incomplete for ' + cfg.DeveloperName +
                ' (Named_Credential_Name__c, External_Credential_Name__c, and Audience__c are required)'
            );
        }
    }

    private static String buildBody(Service_API_Setting__mdt cfg) {
        return 'grant_type=' + GRANT_TYPE +
            '&audience=' + EncodingUtil.urlEncode(cfg.Audience__c, 'UTF-8') +
            '&client_id={!$Credential.' + cfg.External_Credential_Name__c + '.client_id}' +
            '&client_secret={!$Credential.' + cfg.External_Credential_Name__c + '.client_secret}';
    }

    private static RI_Auth0TokenDTO parseResponse(String body) {
        Map<String, Object> parsed;
        try {
            parsed = (Map<String, Object>) JSON.deserializeUntyped(body);
        } catch (Exception e) {
            throw new RI_Auth0Exception('Failed to parse Auth0 mint response: ' + e.getMessage());
        }
        String accessToken = (String) parsed.get('access_token');
        Integer expiresIn = (Integer) parsed.get('expires_in');
        if (String.isBlank(accessToken) || expiresIn == null) {
            throw new RI_Auth0Exception('Auth0 response missing access_token or expires_in: ' + body);
        }
        RI_Auth0TokenDTO dto = new RI_Auth0TokenDTO();
        dto.accessToken = accessToken;
        dto.expiresInSeconds = expiresIn;
        dto.expiresAt = Datetime.now().addSeconds(expiresIn);
        return dto;
    }
}
