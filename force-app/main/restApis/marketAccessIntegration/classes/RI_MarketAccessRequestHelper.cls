/**
 * @description Helper class for request validation and processing in Market Access API
 * @author Saurav Upreti
 * @date 2025
 */
public with sharing class RI_MarketAccessRequestHelper {
    /**
     * @description Validates the request DTO
     * @param requestDTO The request DTO to validate
     * @throws RI_MissingParamException if validation fails
     */
    public static void validateRequest(RI_MarketAccessDTO.MarketAccessRequestDTO requestDTO) {
        if (requestDTO == null) {
            throw new RI_MissingParamException('Request DTO cannot be null');
        }
        
        if (String.isBlank(requestDTO.policyId) && hasMissingDirectParams(requestDTO)) {
            throw new RI_MissingParamException('Either policyId or (riskState, policyType, department) must be provided');
        }
    }

    /**
     * @description Checks if direct parameters are missing
     * @param requestDTO The request DTO to check
     * @return True if any required direct parameter is missing
     */
    private static Boolean hasMissingDirectParams(RI_MarketAccessDTO.MarketAccessRequestDTO requestDTO) {
        return String.isBlank(requestDTO.riskState) || 
               String.isBlank(requestDTO.policyType) || 
               String.isBlank(requestDTO.department);
    }

    /**
     * @description Validates that required fields are present after policy lookup
     * @param requestDTO The request DTO to validate
     * @throws RI_MissingParamException if required fields are missing
     */
    public static void validateRequiredFields(RI_MarketAccessDTO.MarketAccessRequestDTO requestDTO) {
        if (String.isBlank(requestDTO.riskState) || 
            String.isBlank(requestDTO.policyType) || 
            String.isBlank(requestDTO.department)) {
            throw new RI_MissingParamException('Missing required parameters: riskState, policyType, and department are required');
        }
    }

    /**
     * @description Sets default values for optional parameters
     * @param requestDTO The request DTO to set defaults on
     */
    public static void setDefaultValues(RI_MarketAccessDTO.MarketAccessRequestDTO requestDTO) {
        requestDTO.raterAvailable = requestDTO.raterAvailable != null ? requestDTO.raterAvailable : true;
        requestDTO.includeAppointments = requestDTO.includeAppointments != null ? requestDTO.includeAppointments : true;
        requestDTO.includeMarketShare = requestDTO.includeMarketShare != null ? requestDTO.includeMarketShare : true;
    }
}

