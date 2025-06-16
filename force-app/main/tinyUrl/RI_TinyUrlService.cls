/**
 * @description       : Service to create a tiny url for the document
 * @author            : Binod Mishra
 * @group             :
 * @last modified on  : 06-16-2025
 **/
public with sharing class RI_TinyUrlService {
    /**
     * @description Exception class
     */
    public class TinyUrlException extends Exception {
    }

    /**
     * @description Get the Tiny URL settings
     * @return RI_Tiny_URL__c
     */
    private static RI_Tiny_URL__c getSettings() {
        return RI_Tiny_URL__c.getOrgDefaults();
    }

    /**
     * @description Request payload structure
     */
    public class TinyUrlRequest {
        public String url;
        public String domain;
        public String tags;

        /**
         * @description Constructor
         * @param url The long URL to be shortened
         * @param domain The domain to use for the short URL
         * @param tags The tags to use for the short URL
         */
        public TinyUrlRequest(String url, String domain, String tags) {
            this.url = url;
            this.domain = domain;
            this.tags = tags;
        }
    }

    /**
     * @description Response payload inner structure (inside `data`)
     */
    @SuppressWarnings('PMD.FieldNamingConventions, PMD.VariableNamingConventions')
    public class TinyUrlResponse {
        public String tiny_url;
        public String url;
    }

    /**
     * @description Full response wrapper matching actual JSON structure
     */
    public class TinyUrlResponseWrapper {
        public TinyUrlResponse data;
        public Integer code;
        public List<String> errors;
    }

    /**
     * @description Public method to create short URL
     * @param longUrl The long URL to be shortened
     * @param domain The domain to use for the short URL
     * @param tags The tags to use for the short URL
     * @return TinyUrlResponse
     */
    @SuppressWarnings('PMD.ApexSuggestUsingNamedCred')
    public static TinyUrlResponse createShortUrl(String longUrl, String domain, String tags) {
        RI_Tiny_URL__c settings = getSettings();
        if (settings == null || String.isBlank(settings.API_Token__c) || String.isBlank(settings.URL__c)) {
            throw new TinyUrlException('TinyURL settings are not configured properly. Please check custom settings.');
        }

        Http http = new Http();
        HttpRequest request = new HttpRequest();
        request.setEndpoint(settings.URL__c);
        request.setMethod('POST');
        request.setHeader('Content-Type', 'application/json');
        request.setHeader('Authorization', 'Bearer ' + settings.API_Token__c);

        TinyUrlRequest reqBody = new TinyUrlRequest(longUrl, domain, tags);
        request.setBody(JSON.serialize(reqBody));

        try {
            HttpResponse response = http.send(request);

            if (response.getStatusCode() == 200) {
                TinyUrlResponseWrapper wrapper = (TinyUrlResponseWrapper) JSON.deserialize(
                    response.getBody(),
                    TinyUrlResponseWrapper.class
                );
                return wrapper.data;
            } else {
                throw new TinyUrlException(
                    'Error creating short URL. Status code: ' +
                        response.getStatusCode() +
                        ' Response: ' +
                        response.getBody()
                );
            }
        } catch (Exception e) {
            throw new TinyUrlException('Error creating short URL: ' + e.getMessage());
        }
    }
}
