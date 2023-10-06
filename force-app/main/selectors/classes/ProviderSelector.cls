@SuppressWarnings( 'PMD.ApexSOQLInjection')
public with sharing class ProviderSelector {
    @TestVisible
    static List<Provider__c> mockedData;
    static List<String> fieldList = new List<String>{
        'Id',
        'Active__c',
        'External_ID__c',
        'Name',
        'RecordTypeId',
        'Quoting_Active__c',
        'Logo__c',
        'Website__c'
    };

    public static final List<String> ENABLE_MANAGE_CREDENTIAL_FOR_INTEGRATION_TYPES = new List<String> {'EZLYNX','DIRECT'};

    public static List<Provider__c> getProvidersByExternalIds(List<String> carrierCodes) {
        String query = 'SELECT ' + String.join(fieldList, ',') + ' FROM Provider__c';
        query += ' WHERE External_ID__c IN (\'' + String.join(carrierCodes, '\',\'') + '\')';
        return queryData(query);
    }

    public static List<LOBCarrier> getAllAvailableCarriersForCarrierCredentialManagement(){
        List<LOBCarrier> allAvailableCarriersForAllProductAndIntegrationType = LOBCarrierService.getAllCarriers();
        //Since we only need a unique LOBCarrier based on the carrierCode
        //The carrier credentials management doesn't need separate credentials based on the product and since LOBCarrierService.getAllCarriers()
        //gives all the carriers available in all the products.
        Map<String, LOBCarrier> filteredCarrierBasedOnIntegrationTypeAndUniqueCarrier = new Map<String, LOBCarrier>();
            
        for(LOBCarrier lobCarrier : allAvailableCarriersForAllProductAndIntegrationType){
            
            //Only those carriers that has the integration Type as EZLYNX / DIRECT
            for(LOBJurisdiction jurisdiction : lobCarrier.jurisdictions){
                    if(ENABLE_MANAGE_CREDENTIAL_FOR_INTEGRATION_TYPES.contains(jurisdiction.integrationType)){
                        filteredCarrierBasedOnIntegrationTypeAndUniqueCarrier.put(lobCarrier.carrierCode, lobCarrier);
                    }
                }
            }
        
        return filteredCarrierBasedOnIntegrationTypeAndUniqueCarrier.values();
    }

    static List<Provider__c> queryData(String query){
        if(Test.isRunningTest() && mockedData != null){
            return mockedData;
        }
        return Database.query(query);
    }
}