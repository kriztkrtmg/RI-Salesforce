/**
 * @description       : This class is used to make the callouts to the Renegade API for the quoting credentials.
 * @author            : Tridev Rai
 * @group             : Quoting Credentials
 * @last modified on  : 06-03-2025
 **/
public with sharing class RI_QuotingCredsService {
    /**
     * @description The endpoint for quoting credentials API.
     */
    public static final String QUOTING_CREDS_ENDPOINT = '/enigma/api/v1/credentials';
    public static final String QUOTING_CREDS_UID = '/uid/';
    static Renegade_Org_Settings__c settings = Renegade_Org_Settings__c.getOrgDefaults();
    public static final String HOME_PRODUCT = 'HOME';
    public static final String CARRIER_CODES = 'carrierCodes';

    /**
     * @description Makes a POST callout to create quoting credentials.
     * @param credsRequest The request wrapper containing credential details.
     * @return RI_QuotingCredsResponse containing the created credentials.
     */
    public static RI_QuotingCredsResponse makeQuoteCredsPOSTCall(RI_QuotingCredsRequest credsRequest) {
        RI_HttpCalloutUtilityParams params = new RI_HttpCalloutUtilityParams();
        params.setUrlOrNamedCredential(settings.Renegade_Base_URL__c + QUOTING_CREDS_ENDPOINT);
        params.setPayload(JSON.serialize(credsRequest));
        params.setHeaderMap(
            new Map<String, Object>{
                'Content-Type' => 'application/json',
                'Accept' => '*/*',
                'Accept-Encoding' => 'gzip, deflate, br',
                'Connection' => 'keep-alive',
                'Authorization' => getToken()
            }
        );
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

    /**
     * @description Makes a PUT callout to update quoting credentials.
     * @param credsRequest The request wrapper containing credential details.
     * @return RI_QuotingCredsResponse containing the updated credentials.
     */
    public static RI_QuotingCredsResponse makeQuoteCredsPUTCall(RI_QuotingCredsRequest credsRequest) {
        try {
            RI_HttpCalloutUtilityParams params = new RI_HttpCalloutUtilityParams();
            params.setUrlOrNamedCredential(settings.Renegade_Base_URL__c + QUOTING_CREDS_ENDPOINT);
            params.setPayload(JSON.serialize(credsRequest));
            params.setHeaderMap(
                new Map<String, Object>{
                    'Content-Type' => 'application/json',
                    'Accept' => '*/*',
                    'Accept-Encoding' => 'gzip, deflate, br',
                    'Connection' => 'keep-alive',
                    'Authorization' => getToken()
                }
            );
            params.setHttpBodyTypeEnum(RI_HttpBodyTypeEnum.STRING_TYPE);
            String response = (String) RI_HttpCalloutUtility.doPut(params);
            RI_QuotingCredsResponse responseWrapper = new RI_QuotingCredsResponse();
            List<RI_QuotingCredsResponse.QuotingCredential> creds = (List<RI_QuotingCredsResponse.QuotingCredential>) JSON.deserialize(
                response,
                List<RI_QuotingCredsResponse.QuotingCredential>.class
            );
            Logger.debug('Response in makeQuoteCredsPUTCall - ' + response);
            responseWrapper.quotingCredentials = creds;
            return responseWrapper;
        } catch (Exception ex) {
            Logger.error('Error in makeQuoteCredsPUTCall: ' + ex.getMessage(), ex);
            Logger.saveLog();
            throw new AuraHandledException('Error in makeQuoteCredsPUTCall: ' + ex.getMessage());
        } finally {
            Logger.saveLog();
        }
    }

    /**
     * @description Makes a DELETE callout to remove quoting credentials for a user and record.
     * @param userId The user Id.
     * @param recordId The credential record Id to delete.
     * @return The response string from the delete operation.
     */
    public static String makeQuoteCredsDELETECall(String userId, String recordId) {
        try {
            RI_HttpCalloutUtilityParams params = new RI_HttpCalloutUtilityParams();
            params.setUrlOrNamedCredential(
                settings.Renegade_Base_URL__c +
                    QUOTING_CREDS_ENDPOINT +
                    QUOTING_CREDS_UID +
                    userId +
                    '/recordId/' +
                    recordId
            );
            params.setHeaderMap(
                new Map<String, Object>{
                    'Content-Type' => 'application/json',
                    'Accept' => '*/*',
                    'Accept-Encoding' => 'gzip, deflate, br',
                    'Connection' => 'keep-alive',
                    'Authorization' => getToken()
                }
            );
            params.setHttpBodyTypeEnum(RI_HttpBodyTypeEnum.STRING_TYPE);
            String response = (String) RI_HttpCalloutUtility.doDelete(params);
            return response;
        } catch (Exception ex) {
            Logger.error('Error in makeQuoteCredsDELETECall: ' + ex.getMessage(), ex);
            Logger.saveLog();
            throw new AuraHandledException('Error in makeQuoteCredsDELETECall: ' + ex.getMessage());
        } finally {
            Logger.saveLog();
        }
    }

    /**
     * @description Makes a GET callout to retrieve specific quoting credentials for a user and carrier code (HOME product).
     * @param userId The user Id.
     * @param carrierCode The carrier code(s) (comma-separated if multiple).
     * @return RI_QuotingCredsResponse containing the credentials.
     */
    public static RI_QuotingCredsResponse makeGetSpecificCredsGETCall(Id userId, String carrierCode) {
        return makeGetSpecificCredsGETCall(userId, carrierCode, HOME_PRODUCT);
    }

    /**
     * @description Makes a GET callout to retrieve specific quoting credentials for a user, carrier codes, and product.
     * @param userId The user Id.
     * @param carrierCodes The carrier code(s) (comma-separated if multiple).
     * @param product The product code (e.g., 'HOME', 'AUTO').
     * @return RI_QuotingCredsResponse containing the credentials.
     */
    public static RI_QuotingCredsResponse makeGetSpecificCredsGETCall(Id userId, String carrierCodes, String product) {
        RI_HttpCalloutUtilityParams params = new RI_HttpCalloutUtilityParams();
        String fullUrl =
            settings.Renegade_Base_URL__c +
            QUOTING_CREDS_ENDPOINT +
            QUOTING_CREDS_UID +
            userId +
            '/product/' +
            product +
            '?' +
            CARRIER_CODES +
            '=' +
            carrierCodes;

        params.setUrlOrNamedCredential(fullUrl);
        params.setHeaderMap(
            new Map<String, Object>{
                'Content-Type' => 'application/json',
                'Accept' => '*/*',
                'Accept-Encoding' => 'gzip, deflate, br',
                'Connection' => 'keep-alive',
                'Authorization' => getToken()
            }
        );
        params.setHttpBodyTypeEnum(RI_HttpBodyTypeEnum.STRING_TYPE);

        RI_QuotingCredsResponse responseWrapper = new RI_QuotingCredsResponse();
        // setting empty credentials when there is no response from the API
        responseWrapper.quotingCredentials = new List<RI_QuotingCredsResponse.QuotingCredential>();

        String response;

        try {
            response = (String) RI_HttpCalloutUtility.doGet(params);
            Logger.debug('@@Raw response: ' + response);

            List<RI_QuotingCredsResponse.QuotingCredential> creds = (List<RI_QuotingCredsResponse.QuotingCredential>) JSON.deserialize(
                response,
                List<RI_QuotingCredsResponse.QuotingCredential>.class
            );
            responseWrapper.quotingCredentials = creds;
            Logger.debug('@@Successfully deserialized ' + creds.size() + ' credentials');
        } catch (Exception ex) {
            Logger.debug('@@Error in makeGetSpecificCredsGETCall: ' + ex.getMessage());
            Logger.error('@@Error for response: ' + response, ex);
        }

        Logger.saveLog();
        return responseWrapper;
    }

    /**
     * @description Makes a GET callout to retrieve all quoting credentials for a user.
     * @param userId The user Id.
     * @return RI_QuotingCredsResponse containing all credentials for the user.
     */
    public static RI_QuotingCredsResponse getAllQuotingCredForUserGETCall(Id userId) {
        try {
            RI_HttpCalloutUtilityParams params = new RI_HttpCalloutUtilityParams();
            params.setUrlOrNamedCredential(
                settings.Renegade_Base_URL__c + QUOTING_CREDS_ENDPOINT + QUOTING_CREDS_UID + userId
            );
            params.setHeaderMap(
                new Map<String, Object>{
                    'Content-Type' => 'application/json',
                    'Accept' => '*/*',
                    'Accept-Encoding' => 'gzip, deflate, br',
                    'Connection' => 'keep-alive',
                    'Authorization' => getToken()
                }
            );
            params.setHttpBodyTypeEnum(RI_HttpBodyTypeEnum.STRING_TYPE);
            String response = (String) RI_HttpCalloutUtility.doGet(params);
            RI_QuotingCredsResponse responseWrapper = new RI_QuotingCredsResponse();
            List<RI_QuotingCredsResponse.QuotingCredential> creds = (List<RI_QuotingCredsResponse.QuotingCredential>) JSON.deserialize(
                response,
                List<RI_QuotingCredsResponse.QuotingCredential>.class
            );
            Logger.debug('Response in getAllQuotingCredForUserGETCall - ' + response);
            responseWrapper.quotingCredentials = creds;
            return responseWrapper;
        } catch (Exception ex) {
            Logger.error('Error in getAllQuotingCredForUserGETCall: ' + ex.getMessage(), ex);
            Logger.saveLog();
            throw new AuraHandledException('Error in getAllQuotingCredForUserGETCall: ' + ex.getMessage());
        } finally {
            Logger.saveLog();
        }
    }

    /**
     * @description Returns the Bearer token for Renegade API authentication.
     * @return The Bearer token string.
     */
    public static String getToken() {
        return 'Bearer ' + RI_RenegadeAuthCalloutService.getTokenForLabel(System.Label.Renegade_Cache_Name);
    }
}
