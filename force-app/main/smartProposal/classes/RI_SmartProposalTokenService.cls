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

        // Ensure base URL ends with slash
        // String baseUrl = settings.url__c.endsWith('/') ? settings.url__c : settings.url__c + '/';

        // Step 2: Retrieve Bearer Token
        String token = RI_KaleidoscopeHTTPService.getToken(settings);
        return token;
    }
}
