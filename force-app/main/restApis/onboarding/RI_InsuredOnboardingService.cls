public with sharing class RI_InsuredOnboardingService {
    public static void logRequest(RI_InsuredOnboardingPayload request) {
        System.debug('RI_InsuredOnboardingService.logRequest: ' + JSON.serialize(request));
    }

    public static void processRequest(RI_InsuredOnboardingPayload request) {
        
        // update account onboarding fields
        Account onboardingAccount = new Account(
            Id = request.accountId,
            Onboarding_Status__c = request.onboardingStatus,
            Assets_Owned__c = String.join(request.assetsOwned, ';')
        );

        update onboardingAccount;

        // create policy onboarding records
        List<VRNA__Policy__c> policies = new List<VRNA__Policy__c>();
    }
}