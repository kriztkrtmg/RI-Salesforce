public without sharing class RI_RNQ_Controller {
    
    @AuraEnabled(cacheable=true)
    public static String getLobFromPolicyType(String policyType) {
        return RI_RNQ_Config.POLICY_TYPE_LOB_MAPPING.get(policyType);
    }
    
    @AuraEnabled
    public static List<RI_CarrierWrapper> getCarriersForStateAndLOB(String lobType, String stateCode) {

        List<RI_LOBCarrier> lobCarriers = RI_RNQ_LOBCarrierService.getLOBCarriers(lobType, stateCode);
        List<RI_CarrierWrapper> allCarriers = RI_LOBCarrier.convertToCarrierWrapper(lobCarriers);

        List<RI_CarrierWrapper> filteredCarriers = new List<RI_CarrierWrapper>();
        for (RI_CarrierWrapper carrier : allCarriers) {
            if (RI_RNQ_Config.INTEGRATION_TYPES.contains(carrier.integrationType)) {
                filteredCarriers.add(carrier);
            }
        }

        return filteredCarriers;
    }

    @AuraEnabled
    public static List<Carrier_Attribute__c> getCarrierAttribute(RI_RNQ_CarrierAttributeDto filterSet){

        String baseQuery = RI_RNQ_QueryHelper.getCarrierAttributeBaseQuery();
        return RI_RNQ_QueryHelper.fetchCarrierAttributes(filterSet, baseQuery);
    }

}