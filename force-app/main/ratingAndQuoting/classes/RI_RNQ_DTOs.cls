public class RI_RNQ_DTOs {

    // Main DTO exposed to LWC or external systems
    public class RI_LOBCarrierDTO {
        @AuraEnabled public String carrierCode;
        @AuraEnabled public String carrierName;
        @AuraEnabled public String carrierWebsite;
        @AuraEnabled public String carrierLogo;
        @AuraEnabled public Map<String, List<String>> availability = new Map<String, List<String>>();
    }

    // DTO representing the raw carrier data from external API
    public class LineOfBusinessDTO {
        public String carrierCode;
        public String carrierName;
        public String lineOfBusiness;
        public String carrierWebsite;
        public String carrierLogo;
        public List<JurisdictionDTO> jurisdictions;
    }

    // DTO representing jurisdiction-level information
    public class JurisdictionDTO {
        public String stateOrProvinceName;
        public String stateOrProvinceCode;
        public String integrationType;
    }
}
