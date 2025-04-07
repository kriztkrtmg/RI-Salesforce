public with sharing class RI_RatingAndQuoting_Token {
    
    public static String getAuthToken() {
        
        Cache.OrgPartition orgPart = getCachePartition();
        String cachedToken = (String) orgPart.get(RI_RatingAndQuoting_Config.TOKEN_CACHE_KEY);
        DateTime cachedExpiry = (DateTime) orgPart.get(RI_RatingAndQuoting_Config.TOKEN_EXPIRY_CACHE_KEY);
        
        // Return cached token if valid
        if (cachedToken != null && cachedExpiry != null && cachedExpiry > DateTime.now()) {
            return cachedToken;
        }
        
        // Generate new token if cache is empty or expired
        return generateAuthToken();
    }
    
    /**
     * Generates a new authentication token and stores it in cache.
     * @return New access token as a String.
     * @throws Cache.CacheException if the cache partition is missing.
     * @throws CalloutException if token generation fails.
     */
    private static String generateAuthToken() {
        
        // Fetch credentials from Custom Settings
        Renegade_Creds__c creds = Renegade_Creds__c.getOrgDefaults();
        Renegade_Org_Settings__c setting = Renegade_Org_Settings__c.getOrgDefaults();
        
        String tokenUrl = setting.Auth_Base_URL__c + '/' + RI_RatingAndQuoting_Config.AUTH_ENDPOINT;
        String credentials = creds.Auth_Username__c + ':' + creds.Auth_Password__c;
        String authHeader = 'Basic ' + EncodingUtil.base64Encode(Blob.valueOf(credentials));
        String requestBody = 'grant_type=password' +
            '&username=' + creds.User_Name__c +
            '&password=' + creds.Password__c;
        
        // Prepare HTTP request
        HttpRequest req = new HttpRequest();
        req.setEndpoint(tokenUrl);
        req.setMethod('POST');
        req.setHeader('Authorization', authHeader);
        req.setHeader('Content-Type', 'application/x-www-form-urlencoded');
        req.setBody(requestBody);
        
        // Send request and handle response
        Http http = new Http();
        HttpResponse res = http.send(req);
        system.debug('res :'+ res);
        
        if (res.getStatusCode() == 200) {
            // Deserialize response into TokenDto
            TokenDto response = (TokenDto)JSON.deserialize(res.getBody(), TokenDto.class);
            validateTokenResponse(response);
            
            // Store token in cache
            Cache.OrgPartition orgPart = getCachePartition();
            DateTime expiryTime = DateTime.now().addSeconds(Integer.valueOf(response.expires_in));
            storeTokenInCache(orgPart, response.access_token, expiryTime);

            return response.access_token;

        } else {
            throw new CalloutException('Failed to generate token: ' + res.getBody());
        }
    }
    
    /**
     * Fetches the cache partition and throws an exception if it doesn't exist.
     * @return Cache.OrgPartition object.
     */
    private static Cache.OrgPartition getCachePartition() {
        Cache.OrgPartition orgPart = Cache.Org.getPartition(RI_RatingAndQuoting_Config.CACHE_PARTITION);
        if (orgPart == null) {
            throw new Cache.CacheException('Cache partition not found: ' + RI_RatingAndQuoting_Config.CACHE_PARTITION);
        }
        return orgPart;
    }
    
    /**
     * Stores the token and its expiry in the cache partition.
     * @param orgPart Cache.OrgPartition object.
     * @param token The access token to store.
     * @param expiryTime The expiry time of the token.
     */
    private static void storeTokenInCache(Cache.OrgPartition orgPart, String token, DateTime expiryTime) {
        orgPart.put(RI_RatingAndQuoting_Config.TOKEN_CACHE_KEY, token);
        orgPart.put(RI_RatingAndQuoting_Config.TOKEN_EXPIRY_CACHE_KEY, expiryTime);
    }
    
    /**
     * Validates the token response for null or missing fields.
     * @param response TokenDto containing the response data.
     * @throws CalloutException if response fields are invalid.
     */
    private static void validateTokenResponse(TokenDto response) {
        if (response.access_token == null || response.expires_in == null) {
            throw new CalloutException(RI_RatingAndQuoting_Config.TOKEN_VALIDATE_EXCEPTION);
        }
    }
    
    private class TokenDto {
        private String access_token;
        private String expires_in;
    } 

}