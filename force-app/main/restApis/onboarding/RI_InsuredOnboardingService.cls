@SuppressWarnings('PMD.ApexCRUDViolation')
public with sharing class RI_InsuredOnboardingService {
    public static void processRequest(RI_InsuredOnboardingPayload request) {
        
        Account onboardingAccount = new Account(Id = request.accountId);

        if(request.onboardingStatus != null) {
            onboardingAccount.Onboarding_Status__c = request.onboardingStatus;
        }
        if(request.assetsOwned != null) {
            onboardingAccount.Assets_Owned__c = String.join(request.assetsOwned, ';');
        }  
        if(request.ownedPolicies != null) {
            onboardingAccount.Owned_Policies__c = String.join(request.ownedPolicies, ';');
        }

        
        update onboardingAccount;
    }
}