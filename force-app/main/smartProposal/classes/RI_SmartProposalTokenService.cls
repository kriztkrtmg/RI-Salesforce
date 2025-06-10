public with sharing class RI_SmartProposalTokenService {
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
        String baseUrl = settings.url__c.endsWith('/') ? settings.url__c : settings.url__c + '/';

        // Step 2: Retrieve Bearer Token
        String token = RI_KaleidoscopeHTTPService.getToken(settings);
        return token;
    }
}
