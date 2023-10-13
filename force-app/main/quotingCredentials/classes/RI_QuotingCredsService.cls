public with sharing class RI_QuotingCredsService {
    public static final String QUOTING_CREDS_ENDPOINT =  '/enigma/api/v1/credentials';
    public static final String QUOTING_CREDS_UID = '/uid/';
    static Renegade_Org_Settings__c settings = Renegade_Org_Settings__c.getOrgDefaults();
    public static final String HOME_PRODUCT = 'HOME';
    public static final String CARRIER_CODES = 'carrierCodes';
    public static final String RENEGADE_AUTH_API = 'callout:Renegade_Auth';
    public static RI_QuotingCredsResponse makeQuoteCredsPOSTCall(RI_QuotingCredsRequest credsRequest) {
        RI_HttpCalloutUtilityParams params = new RI_HttpCalloutUtilityParams();
        params.setUrlOrNamedCredential(settings.Renegade_Base_URL__c + QUOTING_CREDS_ENDPOINT);
        params.setPayload(JSON.serialize(credsRequest));
        params.setHeaderMap(new Map<String, Object>{
            'Content-Type' => 'application/json',
            'Accept' => '*/*',
            'Accept-Encoding' => 'gzip, deflate, br',
            'Connection' => 'keep-alive',
            'Authorization' => getToken()
        });
        params.setHttpBodyTypeEnum(RI_HttpBodyTypeEnum.STRING_TYPE);
        String response = (String) RI_HttpCalloutUtility.doPost(params);
        RI_QuotingCredsResponse responseWrapper = new RI_QuotingCredsResponse();
        List<RI_QuotingCredsResponse.QuotingCredential> creds = (List<RI_QuotingCredsResponse.QuotingCredential>) JSON.deserialize(
            response,
            List<RI_QuotingCredsResponse.QuotingCredential>.class
        );
        responseWrapper.quotingCredentials = creds;
        return responseWrapper;
    }

    public static RI_QuotingCredsResponse makeQuoteCredsPUTCall(RI_QuotingCredsRequest credsRequest) {
        RI_HttpCalloutUtilityParams params = new RI_HttpCalloutUtilityParams();
        params.setUrlOrNamedCredential(settings.Renegade_Base_URL__c + QUOTING_CREDS_ENDPOINT);
        params.setPayload(JSON.serialize(credsRequest));
        params.setHeaderMap(new Map<String, Object>{
            'Content-Type' => 'application/json',
            'Accept' => '*/*',
            'Accept-Encoding' => 'gzip, deflate, br',
            'Connection' => 'keep-alive',
            'Authorization' => getToken()
        });
        params.setHttpBodyTypeEnum(RI_HttpBodyTypeEnum.STRING_TYPE);
        String response = (String) RI_HttpCalloutUtility.doPut(params);
        RI_QuotingCredsResponse responseWrapper = new RI_QuotingCredsResponse();
        List<RI_QuotingCredsResponse.QuotingCredential> creds = (List<RI_QuotingCredsResponse.QuotingCredential>) JSON.deserialize(
            response,
            List<RI_QuotingCredsResponse.QuotingCredential>.class
        );
        System.debug('response string - ' + response);
        System.debug(creds);
        responseWrapper.quotingCredentials = creds;
        System.debug(responseWrapper);
        return responseWrapper;
    }
    
    public static String makeQuoteCredsDELETECall(String userId, String recordId) {
        RI_HttpCalloutUtilityParams params = new RI_HttpCalloutUtilityParams();
        params.setUrlOrNamedCredential(
            settings.Renegade_Base_URL__c +
            QUOTING_CREDS_ENDPOINT +
            QUOTING_CREDS_UID +
            userId + '/recordId/' +
            recordId
        );
        params.setHeaderMap(new Map<String, Object>{
            'Content-Type' => 'application/json',
            'Accept' => '*/*',
            'Accept-Encoding' => 'gzip, deflate, br',
            'Connection' => 'keep-alive',
            'Authorization' => getToken()
        });
        params.setHttpBodyTypeEnum(RI_HttpBodyTypeEnum.STRING_TYPE);
        String response = (String) RI_HttpCalloutUtility.doDelete(params);

        return response;
    }
    
    public static RI_QuotingCredsResponse makeGetSpecificCredsGETCall(Id userId, String carrierCode){
        RI_HttpCalloutUtilityParams params = new RI_HttpCalloutUtilityParams();
        params.setUrlOrNamedCredential(
            settings.Renegade_Base_URL__c +
            QUOTING_CREDS_ENDPOINT +
            QUOTING_CREDS_UID +
            userId + '/product/' +
            HOME_PRODUCT + '?' +
            CARRIER_CODES + '=' +
            carrierCode
        );
        params.setHeaderMap(new Map<String, Object>{
            'Content-Type' => 'application/json',
            'Accept' => '*/*',
            'Accept-Encoding' => 'gzip, deflate, br',
            'Connection' => 'keep-alive',
            'Authorization' => getToken()
        });
        params.setHttpBodyTypeEnum(RI_HttpBodyTypeEnum.STRING_TYPE);
        String response = (String) RI_HttpCalloutUtility.doGet(params);
        RI_QuotingCredsResponse responseWrapper = new RI_QuotingCredsResponse();
        List<RI_QuotingCredsResponse.QuotingCredential> creds = (List<RI_QuotingCredsResponse.QuotingCredential>) JSON.deserialize(
            response,
            List<RI_QuotingCredsResponse.QuotingCredential>.class
        );
        System.debug('response string - ' + response);
        System.debug(creds);
        responseWrapper.quotingCredentials = creds;
        System.debug(responseWrapper);
        return responseWrapper;
    }

    public static RI_QuotingCredsResponse getAllQuotingCredForUserGETCall(Id userId){
        RI_HttpCalloutUtilityParams params = new RI_HttpCalloutUtilityParams();
        params.setUrlOrNamedCredential(
            settings.Renegade_Base_URL__c +
            QUOTING_CREDS_ENDPOINT +
            QUOTING_CREDS_UID +
            userId
        );
        params.setHeaderMap(new Map<String, Object>{
            'Content-Type' => 'application/json',
            'Accept' => '*/*',
            'Accept-Encoding' => 'gzip, deflate, br',
            'Connection' => 'keep-alive',
            'Authorization' => getToken()
        });
        params.setHttpBodyTypeEnum(RI_HttpBodyTypeEnum.STRING_TYPE);
        String response = (String) RI_HttpCalloutUtility.doGet(params);
        RI_QuotingCredsResponse responseWrapper = new RI_QuotingCredsResponse();
        List<RI_QuotingCredsResponse.QuotingCredential> creds = (List<RI_QuotingCredsResponse.QuotingCredential>) JSON.deserialize(
            response,
            List<RI_QuotingCredsResponse.QuotingCredential>.class
        );
        System.debug('response string - ' + response);
        System.debug(creds);
        responseWrapper.quotingCredentials = creds;
        System.debug(responseWrapper);
        return responseWrapper;
    }

    public static String getToken() {
        return 'Bearer ' + RI_ RenegadeAuthCalloutService.getTokenForLabel(System.Label.Renegade_Cache_Name);
    }
}