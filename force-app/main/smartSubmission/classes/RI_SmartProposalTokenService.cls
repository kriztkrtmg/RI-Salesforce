/**
 * @description
 * Service class used to retrieve a Bearer token for authenticating with the Kaleidoscope API.
 * This class is designed for use in the Smart Proposal Lightning flow.
 *
 * TODOs:
 * - Run static code analysis using scripts/pipeline/codeScanner.sh
 * - Fix PMD rule violations
 * - Write unit tests to validate token retrieval and error handling
 */
public with sharing class RI_SmartProposalTokenService {
    /**
     * @description
     * Retrieves a Bearer token from the external Kaleidoscope API using org-level credentials.
     * Validates that the necessary configuration (e.g., URL) is present before making the API call.
     *
     * @return A Bearer token string to be used for authenticating with Kaleidoscope services.
     * @throws AuraHandledException If required configuration (e.g., API URL) is missing.
     */
    @AuraEnabled(cacheable=false)
    public static String getBearerToken() {
        //TODO run code scanner and fix all the issues and PMD issues
        //scripts/pipeline/codeScanner.sh force-app/main/smartProposal/classes/RI_SmartProposalTokenService.cls
        //Write unit tests for this class

        // Step 1: Get API settings
        RI_Kaleidoscope_Creds__c settings = RI_Kaleidoscope_Creds__c.getOrgDefaults();
        if (settings == null || String.isBlank(settings.url__c)) {
            throw new AuraHandledException('Missing Kaleidoscope API URL in settings.');
        }

        // Step 2: Retrieve Bearer Token
        String token = RI_KaleidoscopeHTTPService.getToken(settings, false);
        return token;
    }

    /**
     * @description
     * Forces a fresh Bearer token by bypassing the org cache and re-authenticating with
     * Kaleidoscope. Intended for callers that just received a 401 from a downstream
     * Kaleidoscope call and need to retry with a new token.
     *
     * @return A freshly issued Bearer token.
     * @throws AuraHandledException If required configuration is missing or auth fails.
     */
    @AuraEnabled(cacheable=false)
    public static String refreshBearerToken() {
        RI_Kaleidoscope_Creds__c settings = RI_Kaleidoscope_Creds__c.getOrgDefaults();
        if (settings == null || String.isBlank(settings.url__c)) {
            throw new AuraHandledException('Missing Kaleidoscope API URL in settings.');
        }
        return RI_KaleidoscopeHTTPService.getToken(settings, true);
    }

    /**
     * @description
     * Retrieves the base URL from the Kaleidoscope credentials custom metadata.
     * This method is used by LWC components to get the base URL for API calls.
     *
     * @return The base URL string from the custom metadata settings.
     * @throws AuraHandledException If the URL is not configured in the settings.
     */
    @AuraEnabled(cacheable=true)
    public static String getBaseUrl() {
        RI_Kaleidoscope_Creds__c settings = RI_Kaleidoscope_Creds__c.getOrgDefaults();
        if (settings == null || String.isBlank(settings.url__c)) {
            throw new AuraHandledException('Missing Kaleidoscope API URL in settings.');
        }
        return settings.url__c;
    }
}
