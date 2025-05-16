public with sharing class RI_RNQ_CarrierDataAggregator {
    private static Renegade_Org_Settings__c settings;
    
    private static Renegade_Org_Settings__c getSettings() {
        if (settings == null) {
            settings = Renegade_Org_Settings__c.getOrgDefaults();
        }
        return settings;
    }
    
    @AuraEnabled(cacheable=true)
    public static List<RI_RNQ_DTOs.RI_LOBCarrierDTO> getAllLOBCarriers() {
        try {
            String carriersEndpoint = getSettings().Renegade_Base_URL__c + RI_RNQ_Config.PHOENIX_LOB_ALL_CARRIERS_URL;
            Map<String, RI_RNQ_DTOs.RI_LOBCarrierDTO> carrierMap = new Map<String, RI_RNQ_DTOs.RI_LOBCarrierDTO>();
            
            String response = performGetRequest(carriersEndpoint);
            if (String.isBlank(response)) {
                return new List<RI_RNQ_DTOs.RI_LOBCarrierDTO>();
            }
            
            List<RI_RNQ_DTOs.LineOfBusinessDTO> carriers = (List<RI_RNQ_DTOs.LineOfBusinessDTO>) JSON.deserialize(response, List<RI_RNQ_DTOs.LineOfBusinessDTO>.class);
            processCarriers(carriers, carrierMap);
            
            return carrierMap.values();
        } catch (Exception e) {
            System.debug(LoggingLevel.ERROR, 'Error in getAllLOBCarriers: ' + e.getMessage());
            throw new AuraHandledException('Error retrieving carrier data: ' + e.getMessage());
        }
    }
    
    private static void processCarriers(List<RI_RNQ_DTOs.LineOfBusinessDTO> carriers, Map<String, RI_RNQ_DTOs.RI_LOBCarrierDTO> carrierMap) {
        for (RI_RNQ_DTOs.LineOfBusinessDTO carrier : carriers) {
            List<String> validStates = getValidStates(carrier.jurisdictions);
            if (validStates.isEmpty()) {
                continue;
            }
            
            String key = carrier.carrierCode + ':' + carrier.carrierName;
            RI_RNQ_DTOs.RI_LOBCarrierDTO dto = getOrCreateCarrierDTO(carrierMap, key, carrier);
            updateCarrierAvailability(dto, carrier.lineOfBusiness, validStates);
        }
    }
    
    private static List<String> getValidStates(List<RI_RNQ_DTOs.JurisdictionDTO> jurisdictions) {
        List<String> validStates = new List<String>();
        for (RI_RNQ_DTOs.JurisdictionDTO j : jurisdictions) {
            if (j.integrationType == 'EZLYNX' || j.integrationType == 'DIRECT') {
                validStates.add(j.stateOrProvinceCode);
            }
        }
        return validStates;
    }
    
    private static RI_RNQ_DTOs.RI_LOBCarrierDTO getOrCreateCarrierDTO(
        Map<String, RI_RNQ_DTOs.RI_LOBCarrierDTO> carrierMap, 
        String key, 
        RI_RNQ_DTOs.LineOfBusinessDTO carrier
    ) {
        if (!carrierMap.containsKey(key)) {
            RI_RNQ_DTOs.RI_LOBCarrierDTO dto = new RI_RNQ_DTOs.RI_LOBCarrierDTO();
            dto.carrierCode = carrier.carrierCode;
            dto.carrierName = carrier.carrierName;
            dto.carrierLogo = carrier.carrierLogo;
            dto.carrierWebsite = carrier.carrierWebsite;
            dto.availability = new Map<String, List<String>>();
            carrierMap.put(key, dto);
            return dto;
        }
        return carrierMap.get(key);
    }
    
    private static void updateCarrierAvailability(
        RI_RNQ_DTOs.RI_LOBCarrierDTO dto, 
        String lineOfBusiness, 
        List<String> validStates
    ) {
        if (!dto.availability.containsKey(lineOfBusiness)) {
            dto.availability.put(lineOfBusiness, new List<String>());
        }
        dto.availability.get(lineOfBusiness).addAll(validStates);
    }
    
    private static String performGetRequest(String url) {
        RI_HttpCalloutUtilityParams params = new RI_HttpCalloutUtilityParams();
        params.setUrlOrNamedCredential(url);
        params.setHeaderMap(new Map<String, Object>{
            'Content-Type' => 'application/json',
            'Accept' => '*/*'
        });
        params.setHttpBodyTypeEnum(RI_HttpBodyTypeEnum.STRING_TYPE);
        
        return (String) RI_HttpCalloutUtility.doGet(params);
    }
}
