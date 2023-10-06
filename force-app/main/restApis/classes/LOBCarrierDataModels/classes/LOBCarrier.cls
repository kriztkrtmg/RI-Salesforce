public with sharing class LOBCarrier implements Comparable{
    public String carrierCode,
            carrierName,
            carrierWebsite,
            carrierLogo,
            lineOfBusiness,
            broadLineBusinessCode;
    public Boolean enabled;
    public List<LOBJurisdiction> jurisdictions;

    // Implement compareTo method from Comparable interface
    public Integer compareTo(Object other) {
        LOBCarrier otherCarrier = (LOBCarrier)other;
        return this.carrierCode.compareTo(otherCarrier.carrierCode);
    }

    public static List<CarrierWrapper> convertToCarrierWrapper(List<LOBCarrier> lobCarriers){
        List<CarrierWrapper> carrierWrappers = new List<CarrierWrapper>();
        
        for (LOBCarrier lobCarrier : lobCarriers) {
                CarrierWrapper carrierWrapper = new CarrierWrapper();
                carrierWrapper.carrierName = lobCarrier.carrierName;
                carrierWrapper.carrierCode = lobCarrier.carrierCode;
                carrierWrapper.carrierLogoUrl = lobCarrier.carrierLogo;
                carrierWrapper.carrierWebsite = lobCarrier.carrierWebsite;
                carrierWrapper.carrierLogo = lobCarrier.carrierLogo;
                carrierWrapper.integrationType = lobCarrier.jurisdictions[0].integrationType;
                carrierWrappers.add(carrierWrapper);
            }
            return carrierWrappers;
    }
}