/**
 * @description Helper class for enriching carrier DTOs with appointment and market share data
 * @author Saurav Upreti
 * @date 2025
 */
public with sharing class RI_MarketAccessEnrichmentHelper {
    /**
     * @description Enriches carrier DTOs with appointment and market share data
     * @param carrierDTOs List of carrier DTOs to enrich
     * @param requestDTO The request DTO with enrichment flags
     */
    public static void enrichCarrierData(
        List<RI_MarketAccessDTO.CarrierDTO> carrierDTOs,
        RI_MarketAccessDTO.MarketAccessRequestDTO requestDTO
    ) {
        if (requestDTO.includeAppointments && !carrierDTOs.isEmpty()) {
            enrichWithAppointmentData(carrierDTOs, requestDTO.riskState);
        }
        
        if (requestDTO.includeMarketShare && !carrierDTOs.isEmpty()) {
            List<String> policyTypes = RI_MarketAccessPolicyHelper.parsePolicyTypes(requestDTO.policyType);
            if (!policyTypes.isEmpty()) {
                enrichWithMarketShareData(
                    carrierDTOs,
                    policyTypes[0],
                    requestDTO.riskState
                );
            }
        }
    }

    /**
     * @description Enriches carrier DTOs with appointment data
     * @param carrierDTOs List of carrier DTOs to enrich
     * @param quotingState The quoting state
     */
    public static void enrichWithAppointmentData(
        List<RI_MarketAccessDTO.CarrierDTO> carrierDTOs,
        String quotingState
    ) {
        try {
            List<String> carrierAccountIds = extractCarrierIds(carrierDTOs);
            if (carrierAccountIds.isEmpty()) {
                return;
            }
            
            List<RI_RNQ_AppointmentRequestDto> appointmentRequests = 
                RI_RNQ_Controller.getCarrierAppointmentRequests(carrierAccountIds, quotingState);
            
            Map<String, RI_RNQ_AppointmentRequestDto> appointmentMap = buildAppointmentMap(appointmentRequests);
            applyAppointmentData(carrierDTOs, appointmentMap);
        } catch (Exception e) {
            Logger.error('Error enriching with appointment data: ' + e.getMessage());
        }
    }

    /**
     * @description Enriches carrier DTOs with market share data
     * @param carrierDTOs List of carrier DTOs to enrich
     * @param policyType The policy type
     * @param quotingState The quoting state
     */
    public static void enrichWithMarketShareData(
        List<RI_MarketAccessDTO.CarrierDTO> carrierDTOs,
        String policyType,
        String quotingState
    ) {
        try {
            List<String> carrierAccountIds = extractCarrierIds(carrierDTOs);
            if (carrierAccountIds.isEmpty()) {
                return;
            }
            
            List<Policy_Market_Share__c> marketShareData = 
                RI_RNQ_Controller.getPolicyMarketShare(carrierAccountIds, policyType, quotingState);
            
            Map<String, Decimal> marketShareMap = buildMarketShareMap(marketShareData);
            applyMarketShareData(carrierDTOs, marketShareMap);
        } catch (Exception e) {
            Logger.error('Error enriching with market share data: ' + e.getMessage());
        }
    }

    /**
     * @description Extracts carrier IDs from carrier DTOs
     * @param carrierDTOs List of carrier DTOs
     * @return List of carrier account IDs
     */
    private static List<String> extractCarrierIds(List<RI_MarketAccessDTO.CarrierDTO> carrierDTOs) {
        List<String> carrierAccountIds = new List<String>();
        for (RI_MarketAccessDTO.CarrierDTO dto : carrierDTOs) {
            if (String.isNotBlank(dto.carrierId)) {
                carrierAccountIds.add(dto.carrierId);
            }
        }
        return carrierAccountIds;
    }

    /**
     * @description Builds appointment map from appointment requests
     * @param appointmentRequests List of appointment requests
     * @return Map of carrier account ID to appointment request DTO
     */
    private static Map<String, RI_RNQ_AppointmentRequestDto> buildAppointmentMap(
        List<RI_RNQ_AppointmentRequestDto> appointmentRequests
    ) {
        Map<String, RI_RNQ_AppointmentRequestDto> appointmentMap = new Map<String, RI_RNQ_AppointmentRequestDto>();
        for (RI_RNQ_AppointmentRequestDto appointment : appointmentRequests) {
            appointmentMap.put(appointment.carrierAccountId, appointment);
        }
        return appointmentMap;
    }

    /**
     * @description Applies appointment data to carrier DTOs
     * @param carrierDTOs List of carrier DTOs
     * @param appointmentMap Map of carrier account ID to appointment request DTO
     */
    private static void applyAppointmentData(
        List<RI_MarketAccessDTO.CarrierDTO> carrierDTOs,
        Map<String, RI_RNQ_AppointmentRequestDto> appointmentMap
    ) {
        for (RI_MarketAccessDTO.CarrierDTO dto : carrierDTOs) {
            RI_RNQ_AppointmentRequestDto appointment = appointmentMap.get(dto.carrierId);
            dto.appointmentStatus = appointment != null ? appointment.appointmentStatus : 'Request Now';
            dto.setRequest = appointment != null ? appointment.setRequest : true;
        }
    }

    /**
     * @description Builds market share map from market share data
     * @param marketShareData List of market share records
     * @return Map of carrier account ID to market share value
     */
    private static Map<String, Decimal> buildMarketShareMap(List<Policy_Market_Share__c> marketShareData) {
        Map<String, Decimal> marketShareMap = new Map<String, Decimal>();
        for (Policy_Market_Share__c share : marketShareData) {
            marketShareMap.put(share.Account__c, share.Market_Share__c);
        }
        return marketShareMap;
    }

    /**
     * @description Applies market share data to carrier DTOs
     * @param carrierDTOs List of carrier DTOs
     * @param marketShareMap Map of carrier account ID to market share value
     */
    private static void applyMarketShareData(
        List<RI_MarketAccessDTO.CarrierDTO> carrierDTOs,
        Map<String, Decimal> marketShareMap
    ) {
        for (RI_MarketAccessDTO.CarrierDTO dto : carrierDTOs) {
            Decimal shareValue = marketShareMap.get(dto.carrierId);
            if (shareValue != null) {
                dto.marketShareValue = shareValue;
                dto.marketShareName = shareValue + ' %';
            }
        }
    }
}

