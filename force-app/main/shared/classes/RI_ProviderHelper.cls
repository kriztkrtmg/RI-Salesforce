@SuppressWarnings('PMD.CognitiveComplexity')
public with sharing class RI_ProviderHelper {
    public static final Id PROVIDER_RECORD_TYPE_ID_CARRIER = Schema.SObjectType.Provider__c
        .getRecordTypeInfosByDeveloperName().get('Carrier').getRecordTypeId();

    public static Map<String, Provider__c> getProvidersByCarrierCodes(List<String> carrierCodes) {
        Map<String, Provider__c> providersByCarrierCodes = new Map<String, Provider__c>();
        List<Provider__c> providers = RI_PropertySelector.getProvidersByExternalIds(carrierCodes);
        if (!providers.isEmpty()) {
            for (Provider__c provider : providers) {
                providersByCarrierCodes.put(provider.External_ID__c, provider);
            }
        }

        return providersByCarrierCodes;
    }
}