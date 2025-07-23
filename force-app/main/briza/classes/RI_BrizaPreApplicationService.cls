/**
 * @description Service class for managing Briza pre-application operations.
 * This service handles the creation and updating of pre-applications in the Briza system,
 * which are used to collect initial information before creating full applications.
 *
 * @author Christopher Thokar
 */
public class RI_BrizaPreApplicationService {
    // /**
    //  * @description Retrieves an existing pre-application from Briza API
    //  * @param policyId The Salesforce Policy ID to retrieve pre-application answers for
    //  * @param preApplicationId The Briza pre-application ID to retrieve
    //  * @return RI_BrizaDTO.ResponseDTO containing the pre-application data and process type
    //  */
    // public static RI_BrizaDTO.ResponseDTO getApplication(String policyId, String preApplicationId) {
    //     RI_Briza__c settings = RI_BrizaHelper.getCustomSetting();
    //     String endpoint = settings.Api_Url__c + '/pre-applications/' + preApplicationId;
    //     Map<String, String> headers = RI_BrizaConfig.getHeaders(settings.Api_Key__c);
    //     HttpResponse response = RI_BrizaCalloutUtility.doGet(endpoint, headers);
    //     Map<String, Object> responseBody = (Map<String, Object>) JSON.deserializeUntyped(response.getBody());
    //     RI_BrizaDTO.ApplicationDTO transformedResponse = RI_BrizaService.transformResponse(responseBody);
    //     if (transformedResponse.answers == null || transformedResponse.answers.isEmpty()) {
    //         transformedResponse.answers = RI_BrizaHelper.getPreApplicationAnswers(policyId);
    //     }
    //     RI_BrizaDTO.ResponseDTO methodResponse = new RI_BrizaDTO.ResponseDTO();
    //     methodResponse.application = transformedResponse;
    //     methodResponse.processType = 'pre-application';
    //     return methodResponse;
    // }

    /**
     * @description Creates a new pre-application in the Briza system for the specified policy.
     * This method initiates a new pre-application with basic brokerage information and
     * populates it with answers from the Salesforce policy record.
     *
     * @param policyId The Salesforce Policy ID to create a pre-application for
     * @return RI_BrizaDTO.ResponseDTO containing the created pre-application data with process type 'pre-application'
     * @throws CalloutException when the Briza API call fails
     * @throws RI_BrizaCalloutUtility.BrizaCalloutException when there's an error in the request processing
     */
    public static RI_BrizaDTO.ResponseDTO createApplication(String policyId) {
        try {
            Logger.info('RI_BrizaPreApplicationService.createApplication Started:');
            RI_Briza__c settings = RI_BrizaHelper.getCustomSetting();
            String endpoint = settings.Api_Url__c + '/pre-applications';
            Map<String, String> headers = RI_BrizaConfig.getHeaders(settings.Api_Key__c);
            Map<String, Object> requestBody = new Map<String, Object>{
                'brokerageId' => settings.Brokerage_Id__c,
                'links' => new List<Map<String, String>>{ new Map<String, String>{ 'type' => 'brokerage' } }
            };
            HttpResponse response = RI_BrizaCalloutUtility.doPost(endpoint, headers, JSON.serialize(requestBody));
            Map<String, Object> responseBody = (Map<String, Object>) JSON.deserializeUntyped(response.getBody());
            RI_BrizaDTO.ApplicationDTO transformedResponse = RI_BrizaService.transformResponse(responseBody);
            transformedResponse.answers = RI_BrizaHelper.getPreApplicationAnswers(policyId);
            RI_BrizaDTO.ResponseDTO methodResponse = new RI_BrizaDTO.ResponseDTO();
            methodResponse.application = transformedResponse;
            methodResponse.processType = 'pre-application';
            Logger.info('RI_BrizaPreApplicationService.createApplication Ended: ' + JSON.serialize(methodResponse));
            Logger.saveLog();
            return methodResponse;
        } catch (Exception e) {
            Logger.error('Error creating pre-application', e);
            Logger.saveLog();
            throw RI_BrizaCalloutUtility.throwException(e.getMessage());
        }
    }

    /**
     * @description Updates an existing pre-application with new answer data and then creates a full application.
     * This method performs a two-step process: first updating the pre-application with provided answers,
     * then creating a full application from the updated pre-application.
     *
     * @param policyId The Salesforce Policy ID associated with the pre-application
     * @param preApplicationId The Briza pre-application ID to update
     * @param requestBody Map containing the answers/data to update the pre-application with
     * @return RI_BrizaDTO.ResponseDTO containing the newly created full application data
     * @throws CalloutException when the Briza API calls fail
     * @throws RI_BrizaCalloutUtility.BrizaCalloutException when there's an error in the request processing
     */
    public static RI_BrizaDTO.ResponseDTO patchApplication(
        String policyId,
        String preApplicationId,
        Map<String, Object> requestBody
    ) {
        try {
            Logger.info('RI_BrizaPreApplicationService.patchApplication Started:');
            Map<String, Object> payload = new Map<String, Object>();
            payload.put('answers', requestBody);
            RI_Briza__c settings = RI_BrizaHelper.getCustomSetting();
            String endpoint = settings.Api_Url__c + '/pre-applications/' + preApplicationId;
            Map<String, String> headers = RI_BrizaConfig.getHeaders(settings.Api_Key__c);
            // PATCH pre-application with answers - response not needed, only success/failure matters
            RI_BrizaCalloutUtility.doPatch(endpoint, headers, JSON.serialize(payload));
            Logger.info('RI_BrizaPreApplicationService.patchApplication Patched:');
            Logger.saveLog();
            return RI_BrizaApplicationService.createApplication(policyId, preApplicationId);
        } catch (Exception e) {
            Logger.error('Error patching pre-application', e);
            Logger.saveLog();
            throw RI_BrizaCalloutUtility.throwException(e.getMessage());
        }
    }
}
