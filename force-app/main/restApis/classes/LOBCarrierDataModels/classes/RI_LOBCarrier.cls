public with sharing class RI_LOBCarrier implements Comparable{
    public String carrierCode,
            carrierName,
            carrierWebsite,
            carrierLogo,
            lineOfBusiness,
            broadLineBusinessCode;
    public Boolean enabled;
    public List<RI_LOBJurisdiction> jurisdictions;

    // Implement compareTo method from Comparable interface
    public Integer compareTo(Object other) {
        RI_LOBCarrier otherCarrier = (RI_LOBCarrier)other;
        return this.carrierCode.compareTo(otherCarrier.carrierCode);
    }

    public static List<RI_CarrierWrapper> convertToCarrierWrapper(List<RI_LOBCarrier> lobCarriers){
        List<RI_CarrierWrapper> carrierWrappers = new List<RI_CarrierWrapper>();
        
        for (RI_LOBCarrier lobCarrier : lobCarriers) {
                RI_CarrierWrapper carrierWrapper = new RI_CarrierWrapper();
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