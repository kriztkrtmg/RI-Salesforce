public class RI_TinyUrlService {
    private static RI_Tiny_URL__c getSettings() {
        return RI_Tiny_URL__c.getOrgDefaults();
    }

    public class TinyUrlRequest {
        public String url;
        public String domain;
        public String tags;

        public TinyUrlRequest(String url, String domain, String tags) {
            this.url = url;
            this.domain = domain;
            this.tags = tags;
        }
    }

    public class TinyUrlResponse {
        public String data;
        public String code;
        public String errors;
        public String domain;
        public String alias;
        public String tiny_url;
        public String url;
    }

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
                return (TinyUrlResponse) JSON.deserialize(response.getBody(), TinyUrlResponse.class);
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

    public class TinyUrlException extends Exception {
    }
}
