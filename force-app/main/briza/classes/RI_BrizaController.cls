/**
 * @description Controller class for handling Briza API integrations and data transformations.
 * This class provides methods for interacting with the Briza platform to retrieve
 * business classes, product information, and transform API responses into DTOs.
 *
 * @author Christopher Thokar
 */
public class RI_BrizaController {
    /**
     * @description Retrieves the application data from Briza API for a specific policy.
     * This method checks if a quote has been created and retrieves the quote data if available.
     * If no quote exists, it checks if an application has been created and retrieves that data.
     * If no application exists, it creates a new pre-application and returns the response.
     *
     * @param policyId The Salesforce ID of the policy record to retrieve application data for
     * @return RI_BrizaDTO.ResponseDTO containing the application data and process type
     */
    @AuraEnabled
    public static RI_BrizaDTO.ResponseDTO getApplication(String policyId) {
        VRNA__Policy__c policy = RI_BrizaHelper.getPolicy(policyId);
        if (policy.Briza_IsQuoteCreated__c) {
            return RI_BrizaQuoteService.getQuote(policyId, policy.Briza_ApplicationId__c);
        } else if (policy.Briza_ApplicationId__c != null) {
            return RI_BrizaApplicationService.getApplication(policy);
        } else {
            return RI_BrizaPreApplicationService.createApplication(policyId);
        }
    }

    /**
     * @description Patches the pre-application data for a specific policy.
     * This method updates the pre-application data with the provided request body.
     *
     * @param policyId The Salesforce ID of the policy record to patch the pre-application for
     * @param preApplicationId The Briza pre-application ID to patch
     * @param requestBody Map containing the fields to update in the pre-application
     * @return RI_BrizaDTO.ResponseDTO containing the updated pre-application data
     */
    @AuraEnabled
    public static RI_BrizaDTO.ResponseDTO patchPreApplication(
        String policyId,
        String preApplicationId,
        Map<String, Object> requestBody
    ) {
        return RI_BrizaPreApplicationService.patchApplication(policyId, preApplicationId, requestBody);
    }

    /**
     * @description Patches the application data for a specific policy.
     * This method updates the application data with the provided request body.
     *
     * @param policyId The Salesforce ID of the policy record to patch the application for
     * @param applicationId The Briza application ID to patch
     * @param requestBody Map containing the fields to update in the application
     * @return RI_BrizaDTO.ResponseDTO containing the updated application data
     */
    @AuraEnabled
    public static RI_BrizaDTO.ResponseDTO patchApplication(
        String policyId,
        String applicationId,
        Map<String, Object> requestBody
    ) {
        return RI_BrizaApplicationService.patchApplication(policyId, applicationId, requestBody);
    }

    /**
     * @description Patches the application flag for a specific policy.
     * This method updates the application flag for a specific policy.
     *
     * @param policyId The Salesforce ID of the policy record to patch the application flag for
     */
    @AuraEnabled
    public static void patchApplicationFlag(String policyId) {
        Map<String, Object> fieldsToUpdate = new Map<String, Object>{ 'Briza_IsApplicationPatched__c' => true };
        RI_BrizaHelper.updatePolicy(policyId, fieldsToUpdate);
    }

    /**
     * @description Tracks the start of a quote request for a specific policy.
     * This method updates the policy record with the user who requested the quote and the start time.
     *
     * @param policyId The Salesforce ID of the policy record to track the start of a quote request for
     */
    @AuraEnabled
    public static void startQuoteTracking(String policyId) {
        Map<String, Object> fieldsToUpdate = new Map<String, Object>{
            'Quote_Requestor__c' => UserInfo.getUserId(),
            'Quote_Start_Time__c' => System.now()
        };
        RI_BrizaHelper.updatePolicy(policyId, fieldsToUpdate);
    }

    /**
     * @description Retrieves the business classes from Briza API for a specific product type.
     * This method fetches the business classes from the Briza API based on the provided product type slug.
     *
     * @param productTypeSlug The slug of the product type to retrieve business classes for
     * @return RI_BrizaDTO.BusinessClassResponseDTO containing the business classes
     */
    @AuraEnabled(cacheable=true)
    public static RI_BrizaDTO.BusinessClassResponseDTO getBusinessClasses(String productTypeSlug) {
        return RI_BrizaService.getBusinessClasses(productTypeSlug);
    }

    // @AuraEnabled(cacheable=true)
    // public static Map<String, Object> getWorkersCompensationClassCodes(String stateCode) {
    //     return RI_BrizaService.getWorkersCompensationClassCodesByState(stateCode);
    // }

    /**
     * @description Creates Proposed Carrier records from Briza quote data
     * @param quotes Map with 'data' array of quotes and 'policyId' string
     * @return Boolean true if successful, false if error occurred
     */
    @AuraEnabled
    public static Boolean createProposedCarriers(Map<String, Object> quotes) {
        try {
            RI_BrizaDTO.QuoteResponseDTO quoteResponse = (RI_BrizaDTO.QuoteResponseDTO) JSON.deserialize(
                JSON.serialize(quotes),
                RI_BrizaDTO.QuoteResponseDTO.class
            );
            RI_SFObjectDTO.DataContainer container = new RI_SFObjectDTO.DataContainer();
            container.proposedCarriers = RI_BrizaProposedCarrier.mapToProposedCarriers(container, quoteResponse);
            Map<String, Object> salesforceRecords = RI_SFObjectDtoFieldMapper.processor(container);
            List<Proposed_Carrier__c> proposedCarrierRecords = null;
            for (String objectType : salesforceRecords.keySet()) {
                if (!RI_SFObjectDtoUtility.hasObjectAccess(objectType)) {
                    Logger.info('User does not have access to object: ' + objectType);
                    continue;
                }
                Object recordData = salesforceRecords.get(objectType);
                switch on objectType {
                    when 'Proposed_Carrier__c' {
                        proposedCarrierRecords = (List<Proposed_Carrier__c>) recordData;
                    }
                }
            }
            RI_BrizaProposedCarrier.deleteAndCreateProposedCarriers(proposedCarrierRecords, quoteResponse.policyId);
            return true;
        } catch (Exception e) {
            Logger.error('Error in createProposedCarriers method: ' + e.getMessage());
            Logger.saveLog();
            RI_ExceptionUtils.throwAuraHandledException(e.getMessage());
            return false;
        }
    }

    /**
     * @description Resets the quote creation status for a policy, allowing for a new quote to be created.
     *
     * @param policyId The Salesforce ID of the policy record to reset
     * @return Boolean True if the operation was successful, false otherwise
     */
    @AuraEnabled
    public static Boolean requote(String policyId) {
        return RI_BrizaHelper.requote(policyId);
    }

    /**
     * @description Resets the quote creation status and application/pre-application IDs for a policy, allowing for a new quote to be created.
     *
     * @param policyId The Salesforce ID of the policy record to reset
     * @return Boolean True if the operation was successful, false otherwise
     */
    @AuraEnabled
    public static Boolean restartQuote(String policyId) {
        return RI_BrizaHelper.restartQuote(policyId);
    }

    /**
     * @description Retrieves a map of policy types to their corresponding Briza slugs.
     * This method creates a map of policy types to their corresponding Briza slugs,
     * which is used to map policy types to Briza product types.
     *
     * @return Map<String, String> A map of policy types to their corresponding Briza slugs
     */
    @AuraEnabled(cacheable=true)
    public static Map<String, String> getSlugToPolicyTypeMap() {
        Map<String, String> policyTypeMap = new Map<String, String>();
        for (String policyType : RI_BrizaConfig.POLICY_TYPE_MAPPING.keySet()) {
            String slug = RI_BrizaConfig.POLICY_TYPE_MAPPING.get(policyType);
            policyTypeMap.put(slug, policyType);
        }
        return policyTypeMap;
    }
}
