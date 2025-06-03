/**
 * @description       : This class is used to select the providers for the quoting and carrier credential management.
 * @author            : Tridev
 * @group             : 
 * @last modified on  : 06-03-2025
**/
@SuppressWarnings( 'PMD.ApexSOQLInjection')
public with sharing class RI_ProviderSelector {

    /**
     * @description List of integration types for which credential management is enabled.
     */
    public static final List<String> ENABLE_MANAGE_CREDENTIAL_FOR_INTEGRATION_TYPES = new List<String> {'EZLYNX','DIRECT'};

    /**
     * @description
     *   Returns all available carriers for carrier credential management, filtered by integration type (EZLYNX/DIRECT) and uniqueness by carrier code.
     *   This is used for carrier credential management and does not filter by product/LOB or state.
     * @return List<RI_LOBCarrier> - Unique carriers eligible for credential management.
     */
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

    /**
     * @description
     *   Returns eligible carriers for quoting based on the provided LOB (Line of Business) type and state code.
     *   Filters carriers by integration type (EZLYNX/DIRECT).
     * @param lobType The line of business type (e.g., 'PersonalAuto', 'Homeowners').
     * @param stateCode The state code (e.g., 'CA', 'TX').
     * @return List<RI_LOBCarrier> - Carriers eligible for quoting for the given LOB and state.
     */
    public static List<RI_LOBCarrier> getEligibleCarriersForQuoting(String lobType, String stateCode){
        List<RI_LOBCarrier> selectedCarriers = RI_RNQ_Service.getLOBCarriers(lobType, stateCode);
        List<RI_CarrierWrapper> wrapperCarriers = RI_LOBCarrier.convertToCarrierWrapper(selectedCarriers);
        List<RI_CarrierWrapper> filteredCarriers = new List<RI_CarrierWrapper>();
        for(RI_CarrierWrapper carrier : wrapperCarriers){
            if(ENABLE_MANAGE_CREDENTIAL_FOR_INTEGRATION_TYPES.contains(carrier.integrationType)){
                filteredCarriers.add(carrier);
            }
        }
        return filteredCarriers;
    }
}