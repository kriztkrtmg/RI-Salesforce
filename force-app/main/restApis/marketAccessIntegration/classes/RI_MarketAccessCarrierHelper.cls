/**
 * @description Helper class for carrier fetching and processing in Market Access API
 * @author Saurav Upreti
 * @date 2025
 */
public with sharing class RI_MarketAccessCarrierHelper {
    /**
     * @description Fetches carriers from the carrier library controller
     * Supports multiple policy types (comma-separated) and deduplicates results
     * Tracks which policy type(s) each carrier is available for
     * @param requestDTO The request DTO with filter parameters
     * @param carrierPolicyTypesMap Map to populate with carrierId -> Set of policy types
     * @return List of carrier attribute wrappers
     */
    public static List<RI_FilteredCarrierLibraryController.CarrierAttributeWrapper> fetchCarriers(
        RI_MarketAccessDTO.MarketAccessRequestDTO requestDTO,
        Map<Id, Set<String>> carrierPolicyTypesMap
    ) {
        List<String> policyTypes = RI_MarketAccessPolicyHelper.parsePolicyTypes(requestDTO.policyType);
        
        Logger.info('Fetching carriers for riskState=' + requestDTO.riskState + 
                   ', policyTypes=' + String.join(policyTypes, ',') + 
                   ', department=' + requestDTO.department +
                   ', raterAvailable=' + requestDTO.raterAvailable);
        
        Map<Id, RI_FilteredCarrierLibraryController.CarrierAttributeWrapper> uniqueCarriers = 
            new Map<Id, RI_FilteredCarrierLibraryController.CarrierAttributeWrapper>();
        
        for (String policyType : policyTypes) {
            List<RI_FilteredCarrierLibraryController.CarrierAttributeWrapper> carrierWrappers = 
                RI_FilteredCarrierLibraryController.getAvailableCarriers(
                    requestDTO.riskState,
                    policyType.trim(),
                    requestDTO.department,
                    requestDTO.raterAvailable
                );
            
            processCarrierWrappers(carrierWrappers, uniqueCarriers, carrierPolicyTypesMap, policyType);
        }
        
        List<RI_FilteredCarrierLibraryController.CarrierAttributeWrapper> result = 
            new List<RI_FilteredCarrierLibraryController.CarrierAttributeWrapper>(uniqueCarriers.values());
        
        Logger.info('Found ' + result.size() + ' unique carriers across ' + policyTypes.size() + ' policy type(s)');
        
        if (result.isEmpty()) {
            Logger.warn('No carriers found for riskState=' + requestDTO.riskState + 
                       ', policyTypes=' + String.join(policyTypes, ',') + 
                       ', department=' + requestDTO.department +
                       ', raterAvailable=' + requestDTO.raterAvailable);
        }
        
        return result;
    }

    /**
     * @description Processes carrier wrappers and updates unique carriers map and policy types map
     * @param carrierWrappers List of carrier wrappers to process
     * @param uniqueCarriers Map to update with unique carriers
     * @param carrierPolicyTypesMap Map to update with policy types per carrier
     * @param policyType The policy type being processed
     */
    @SuppressWarnings('PMD.ExcessiveParameterList')
    private static void processCarrierWrappers(
        List<RI_FilteredCarrierLibraryController.CarrierAttributeWrapper> carrierWrappers,
        Map<Id, RI_FilteredCarrierLibraryController.CarrierAttributeWrapper> uniqueCarriers,
        Map<Id, Set<String>> carrierPolicyTypesMap,
        String policyType
    ) {
        for (RI_FilteredCarrierLibraryController.CarrierAttributeWrapper wrapper : carrierWrappers) {
            addToUniqueCarriers(uniqueCarriers, wrapper);
            addPolicyTypeToMap(carrierPolicyTypesMap, wrapper.carrierId, policyType);
        }
    }

    /**
     * @description Adds wrapper to unique carriers map if not already present
     * @param uniqueCarriers Map of unique carriers
     * @param wrapper Carrier wrapper to add
     */
    private static void addToUniqueCarriers(
        Map<Id, RI_FilteredCarrierLibraryController.CarrierAttributeWrapper> uniqueCarriers,
        RI_FilteredCarrierLibraryController.CarrierAttributeWrapper wrapper
    ) {
        if (!uniqueCarriers.containsKey(wrapper.carrierId)) {
            uniqueCarriers.put(wrapper.carrierId, wrapper);
        }
    }

    /**
     * @description Adds policy type to carrier policy types map
     * @param carrierPolicyTypesMap Map of carrier policy types
     * @param carrierId Carrier ID
     * @param policyType Policy type to add
     */
    private static void addPolicyTypeToMap(
        Map<Id, Set<String>> carrierPolicyTypesMap,
        Id carrierId,
        String policyType
    ) {
        if (!carrierPolicyTypesMap.containsKey(carrierId)) {
            carrierPolicyTypesMap.put(carrierId, new Set<String>());
        }
        carrierPolicyTypesMap.get(carrierId).add(policyType.trim());
    }

    /**
     * @description Converts CarrierAttributeWrapper list to CarrierDTO list
     * @param carrierWrappers List of carrier attribute wrappers
     * @param carrierPolicyTypesMap Map of carrierId -> Set of policy types (optional, can be null)
     * @return List of carrier DTOs
     */
    public static List<RI_MarketAccessDTO.CarrierDTO> convertToCarrierDTOs(
        List<RI_FilteredCarrierLibraryController.CarrierAttributeWrapper> carrierWrappers,
        Map<Id, Set<String>> carrierPolicyTypesMap
    ) {
        List<RI_MarketAccessDTO.CarrierDTO> carrierDTOs = new List<RI_MarketAccessDTO.CarrierDTO>();
        
        for (RI_FilteredCarrierLibraryController.CarrierAttributeWrapper wrapper : carrierWrappers) {
            RI_MarketAccessDTO.CarrierDTO dto = new RI_MarketAccessDTO.CarrierDTO();
            dto.carrierId = wrapper.carrierId;
            dto.carrierName = wrapper.carrierName;
            dto.commissionStatement = wrapper.commissionStatement;
            dto.commissionPercent = wrapper.commissionPercent;
            dto.carrierUrl = wrapper.carrierUrl;
            dto.newBusiness = wrapper.newBusiness;
            dto.raterAvailable = wrapper.raterAvailable;
            dto.promotions = wrapper.promotions;
            dto.appointmentStatus = null;
            dto.setRequest = null;
            dto.marketShareValue = 0;
            dto.marketShareName = '-';
            
            if (carrierPolicyTypesMap != null && carrierPolicyTypesMap.containsKey(wrapper.carrierId)) {
                dto.availablePolicyTypes = new List<String>(carrierPolicyTypesMap.get(wrapper.carrierId));
            } else {
                dto.availablePolicyTypes = new List<String>();
            }
            
            carrierDTOs.add(dto);
        }
        
        return carrierDTOs;
    }
}

