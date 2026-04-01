/**
 * @description Utility class for Market Access API response building
 * @author Saurav Upreti
 * @date 2025
 */
public with sharing class RI_MarketAccessUtility {
    /**
     * @description Builds the response map with carriers, totalCount, and filters
     * @param carrierDTOs List of carrier DTOs
     * @param requestDTO The request DTO with filter values
     * @return Map containing response data
     */
    public static Map<String, Object> buildResponse(
        List<RI_MarketAccessDTO.CarrierDTO> carrierDTOs,
        RI_MarketAccessDTO.MarketAccessRequestDTO requestDTO
    ) {
        Map<String, Object> result = new Map<String, Object>();
        result.put('carriers', carrierDTOs);
        result.put('totalCount', carrierDTOs.size());
        
        Map<String, String> filters = new Map<String, String>();
        filters.put('riskState', requestDTO.riskState);
        filters.put('policyType', requestDTO.policyType);
        filters.put('department', requestDTO.department);
        result.put('filters', filters);
        
        return result;
    }
}

