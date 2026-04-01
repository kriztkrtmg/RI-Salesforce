/**
 * @description       : Service class for Market Access API to fetch carrier market access data
 * @author            : Saurav Upreti
 * @group             :
 * @last modified on  : 12-24-2025
 * @last modified by  : Saurav Upreti
 **/
public with sharing class RI_MarketAccessService {
    /**
     * @description Gets market access carriers based on request parameters
     * @param requestDTO The request DTO containing filter parameters
     * @return Map containing carriers list, totalCount, and filters
     * @throws RI_MissingParamException if required parameters are missing
     */
    public static Map<String, Object> getMarketAccessCarriers(RI_MarketAccessDTO.MarketAccessRequestDTO requestDTO) {
        try {
            Logger.info('RI_MarketAccessService.getMarketAccessCarriers: start');
            
            RI_MarketAccessRequestHelper.validateRequest(requestDTO);
            RI_MarketAccessPolicyHelper.populatePolicyFieldsIfNeeded(requestDTO);
            RI_MarketAccessRequestHelper.validateRequiredFields(requestDTO);
            RI_MarketAccessRequestHelper.setDefaultValues(requestDTO);
            
            Map<Id, Set<String>> carrierPolicyTypesMap = new Map<Id, Set<String>>();
            List<RI_FilteredCarrierLibraryController.CarrierAttributeWrapper> carrierWrappers = 
                RI_MarketAccessCarrierHelper.fetchCarriers(requestDTO, carrierPolicyTypesMap);
            
            List<RI_MarketAccessDTO.CarrierDTO> carrierDTOs = 
                RI_MarketAccessCarrierHelper.convertToCarrierDTOs(carrierWrappers, carrierPolicyTypesMap);
            RI_MarketAccessEnrichmentHelper.enrichCarrierData(carrierDTOs, requestDTO);
            
            Map<String, Object> result = RI_MarketAccessUtility.buildResponse(carrierDTOs, requestDTO);
            
            Logger.info('RI_MarketAccessService.getMarketAccessCarriers: end, returning ' + carrierDTOs.size() + ' carriers');
            return result;
            
        } catch (RI_MissingParamException e) {
            Logger.error('RI_MarketAccessService.getMarketAccessCarriers: Missing parameter - ' + e.getMessage());
            throw e;
        } catch (Exception e) {
            Logger.error('RI_MarketAccessService.getMarketAccessCarriers: Error - ' + e.getMessage());
            throw new CalloutException('Error fetching market access carriers: ' + e.getMessage());
        } finally {
            Logger.saveLog();
        }
    }
    
}