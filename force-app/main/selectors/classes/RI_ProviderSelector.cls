@SuppressWarnings( 'PMD.ApexSOQLInjection')
public with sharing class RI_ProviderSelector {

    public static final List<String> ENABLE_MANAGE_CREDENTIAL_FOR_INTEGRATION_TYPES = new List<String> {'EZLYNX','DIRECT'};

    public static List<RI_LOBCarrier> getAllAvailableCarriersForCarrierCredentialManagement(){
        List<RI_LOBCarrier> allAvailableCarriersForAllProductAndIntegrationType = RI_LOBCarrierService.getAllCarriers();
        //Since we only need a unique RI_LOBCarrier based on the carrierCode
        //The carrier credentials management doesn't need separate credentials based on the product and since RI_LOBCarrierService.getAllCarriers()
        //gives all the carriers available in all the products.
        Map<String, RI_LOBCarrier> filteredCarrierBasedOnIntegrationTypeAndUniqueCarrier = new Map<String, RI_LOBCarrier>();
            
        for(RI_LOBCarrier lobCarrier : allAvailableCarriersForAllProductAndIntegrationType){
            
            //Only those carriers that has the integration Type as EZLYNX / DIRECT
            for(RI_LOBJurisdiction jurisdiction : lobCarrier.jurisdictions){
                    if(ENABLE_MANAGE_CREDENTIAL_FOR_INTEGRATION_TYPES.contains(jurisdiction.integrationType)){
                        filteredCarrierBasedOnIntegrationTypeAndUniqueCarrier.put(lobCarrier.carrierCode, lobCarrier);
                    }
                }
            }
        
        return filteredCarrierBasedOnIntegrationTypeAndUniqueCarrier.values();
    }
}