/**
 * @description Service class for managing Briza application operations including creation, retrieval, and updates.
 * This class handles all API interactions with the Briza platform for application management.
 * @author Christopher Thokar
 */
public class RI_BrizaApplicationService {
    /**
     * @description Retrieves an application from Briza API by application ID
     * @param applicationId The unique identifier for the application to retrieve
     * @return RI_BrizaDTO.ResponseDTO containing the application data and process type
     */
    @AuraEnabled
    public static RI_BrizaDTO.ResponseDTO getApplication(VRNA__Policy__c policy) {
        Logger.info('RI_BrizaApplicationService.getApplication Started:');
        RI_Briza__c settings = RI_BrizaHelper.getCustomSetting();
        String endpoint = settings.Api_Url__c + '/applications/' + policy.Briza_ApplicationId__c;
        Map<String, String> headers = RI_BrizaConfig.getHeaders(settings.Api_Key__c);
        HttpResponse response = RI_BrizaCalloutUtility.doGet(endpoint, headers);
        Map<String, Object> responseBody = (Map<String, Object>) JSON.deserializeUntyped(response.getBody());
        RI_BrizaDTO.ApplicationDTO transformedResponse = RI_BrizaService.transformResponse(responseBody);
        RI_BrizaDTO.ResponseDTO methodResponse = new RI_BrizaDTO.ResponseDTO();
        if (!policy.Briza_IsApplicationPatched__c) {
            transformedResponse.answers = RI_BrizaApplicationPrefill.prefillApplication(
                policy,
                transformedResponse.answers
            );
        }
        methodResponse.application = transformedResponse;
        methodResponse.processType = 'application';
        Logger.info('RI_BrizaApplicationService.getApplication Ended: ' + JSON.serialize(methodResponse));
        Logger.saveLog();
        return methodResponse;
    }

    /**
     * @description Creates a new application in Briza from a pre-application and updates the associated policy record
     * @param policyId The Salesforce policy record ID to update with the new application details
     * @param preApplicationId The pre-application ID from Briza to convert into a full application
     * @return RI_BrizaDTO.ResponseDTO containing the created application data and process type
     * @throws Exception if the API call fails or if there's an error updating the policy record
     */
    public static RI_BrizaDTO.ResponseDTO createApplication(String policyId, String preApplicationId) {
        try {
            Logger.info('RI_BrizaApplicationService.createApplication Started:');
            RI_Briza__c settings = RI_BrizaHelper.getCustomSetting();
            String endpoint = settings.Api_Url__c + '/applications';
            Map<String, String> headers = RI_BrizaConfig.getHeaders(settings.Api_Key__c);
            Map<String, Object> requestBody = new Map<String, Object>{ 'preApplicationId' => preApplicationId };
            HttpResponse response = RI_BrizaCalloutUtility.doPost(endpoint, headers, JSON.serialize(requestBody));
            Map<String, Object> responseBody = (Map<String, Object>) JSON.deserializeUntyped(response.getBody());
            String applicationId = (String) responseBody.get('id');
            Map<String, Object> fieldsToUpdate = new Map<String, Object>{
                'Briza_ApplicationId__c' => applicationId,
                'Briza_PreApplicationId__c' => preApplicationId
            };
            RI_BrizaHelper.updatePolicy(policyId, fieldsToUpdate);
            RI_BrizaDTO.ApplicationDTO transformedResponse = RI_BrizaService.transformResponse(responseBody);
            RI_BrizaDTO.ResponseDTO methodResponse = new RI_BrizaDTO.ResponseDTO();
            methodResponse.application = transformedResponse;
            methodResponse.processType = 'application';
            Logger.info('RI_BrizaApplicationService.createApplication Ended: ' + JSON.serialize(methodResponse));
            Logger.saveLog();
            return methodResponse;
        } catch (Exception e) {
            Logger.error('Error creating application', e);
            Logger.saveLog();
            throw RI_BrizaCalloutUtility.throwException(e.getMessage());
        }
    }

    /**
     * @description Updates an existing application with new answers/data and automatically creates a quote
     * @param policyId The Salesforce policy record ID associated with the application
     * @param applicationId The unique identifier for the application to update
     * @param requestBody Map containing the answers/data to update the application with
     * @return RI_BrizaDTO.ResponseDTO containing the quote data created after the application update
     * @throws Exception if the PATCH operation fails or if quote creation fails
     */
    public static RI_BrizaDTO.ResponseDTO patchApplication(
        String policyId,
        String applicationId,
        Map<String, Object> requestBody
    ) {
        try {
            Logger.info('RI_BrizaApplicationService.patchApplication Started:');
            Map<String, Object> payload = new Map<String, Object>();
            payload.put('answers', requestBody);
            RI_Briza__c settings = RI_BrizaHelper.getCustomSetting();
            String endpoint = settings.Api_Url__c + '/applications/' + applicationId;
            Map<String, String> headers = RI_BrizaConfig.getHeaders(settings.Api_Key__c);
            // PATCH application with answers - response not needed, only success/failure matters
            RI_BrizaCalloutUtility.doPatch(endpoint, headers, JSON.serialize(payload));
            Logger.info('RI_BrizaApplicationService.patchApplication Quote Patched:');
            Logger.saveLog();
            return RI_BrizaQuoteService.createQuote(policyId, applicationId);
        } catch (Exception e) {
            Logger.error('Error patching application', e);
            Logger.saveLog();
            throw RI_BrizaCalloutUtility.throwException(e.getMessage());
        }
    }
}
