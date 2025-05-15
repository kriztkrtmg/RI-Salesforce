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
        String carriersEndpoint = getSettings().Renegade_Base_URL__c + RI_RNQ_Config.PHOENIX_LOB_ALL_CARRIERS_URL;
        Map<String, RI_RNQ_DTOs.RI_LOBCarrierDTO> carrierMap = new Map<String, RI_RNQ_DTOs.RI_LOBCarrierDTO>();
        
        String response = performGetRequest(carriersEndpoint);
        if (String.isNotBlank(response)) {
            List<RI_RNQ_DTOs.LineOfBusinessDTO> carriers = (List<RI_RNQ_DTOs.LineOfBusinessDTO>) JSON.deserialize(response, List<RI_RNQ_DTOs.LineOfBusinessDTO>.class);
            
            for (RI_RNQ_DTOs.LineOfBusinessDTO carrier : carriers) {
                // Filter valid jurisdictions
                List<String> validStates = new List<String>();
                for (RI_RNQ_DTOs.JurisdictionDTO j : carrier.jurisdictions) {
                    if (j.integrationType == 'EZLYNX' || j.integrationType == 'DIRECT') {
                        validStates.add(j.stateOrProvinceCode);
                    }
                }
                
                if (validStates.isEmpty()) {
                    continue;
                }
                
                String key = carrier.carrierCode + ':' + carrier.carrierName;
                RI_RNQ_DTOs.RI_LOBCarrierDTO dto;
                if (!carrierMap.containsKey(key)) {
                    dto = new RI_RNQ_DTOs.RI_LOBCarrierDTO();
                    dto.carrierCode = carrier.carrierCode;
                    dto.carrierName = carrier.carrierName;
                    dto.carrierLogo = carrier.carrierLogo;
                    dto.carrierWebsite = carrier.carrierWebsite;
                    dto.availability = new Map<String, List<String>>();
                    carrierMap.put(key, dto);
                } else {
                    dto = carrierMap.get(key);
                }
                
                if (!dto.availability.containsKey(carrier.lineOfBusiness)) {
                    dto.availability.put(carrier.lineOfBusiness, new List<String>());
                }
                
                dto.availability.get(carrier.lineOfBusiness).addAll(validStates);
            }
        }
        
        System.debug('Carrier Map Size: ' + carrierMap.size());
        return carrierMap.values();
    }
    
    private static String performGetRequest(String url) {
        Http http = new Http();
        HttpRequest request = new HttpRequest();
        request.setEndpoint(url);
        request.setMethod('GET');
        HttpResponse response = http.send(request);
        return response.getBody();
    }
    
    
}
