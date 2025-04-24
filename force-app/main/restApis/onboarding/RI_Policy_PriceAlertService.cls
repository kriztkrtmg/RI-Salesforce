
public with sharing class RI_Policy_PriceAlertService {

    public static List<RI_Policy_PriceAlertPayload> getAllPriceAlertPolicies(Id accountId) {
        List<VRNA__Policy__c> policies = RI_PolicySelector.getPoliciesWithFields(
            new Set<String>{
                'Id',
                'VRNA__Policy_Type__c',
                'VRNA__Account__c',
                'VRNA__Issuing_Carrier__c',
                'VRNA__Initial_Premium_Amount__c',
                'Price_Alert_Set__c',
                'VRNA__Effective_Date__c',
                'VRNA__Expiration_Date__c'
            },
            new Set<String>{
                'VRNA__Account__c = \'' + accountId + '\'',
                'Creation_Source = \'Onboarding Flow\''
            });

        List<RI_Policy_PriceAlertPayload> policiesPayload = new List<RI_Policy_PriceAlertPayload>();
        for (VRNA__Policy__c policy : policies) {
            RI_Policy_PriceAlertPayload policyPayload = new RI_Policy_PriceAlertPayload();
            policyPayload.policyId = policy.Id;
            policyPayload.accountId = policy.VRNA__Account__c;
            policyPayload.premium = policy.VRNA__Initial_Premium_Amount__c;
            policyPayload.policyType = policy.VRNA__Policy_Type__c;
            policyPayload.issuingCarrier = policy.VRNA__Issuing_Carrier__c;
            policyPayload.effectiveDate = policy.VRNA__Effective_Date__c.format();
            policyPayload.expirationDate = policy.VRNA__Expiration_Date__c.format();
            policyPayload.priceAlertSet = policy.Price_Alert_Set__c;

            policiesPayload.add(policyPayload);
        }
        return policiesPayload;
    }

    @SuppressWarnings('PMD.ApexCRUDViolation')
    public static void updatePriceAlertPolicy(RI_Policy_PriceAlertPayload policy) {
        VRNA__Policy__c policyToUpdate = new VRNA__Policy__c(
            Id = policy.policyId,
            VRNA__Initial_Premium_Amount__c = policy.premium,
            VRNA__Issuing_Carrier__c = policy.issuingCarrier,
            VRNA__Effective_Date__c = Date.valueOf(policy.effectiveDate),
            VRNA__Expiration_Date__c = Date.valueOf(policy.expirationDate),
            Price_Alert_Set__c = policy.priceAlertSet,
            Creation_Source__c = 'Onboarding Flow'
        );
        update policyToUpdate;
    }
}
