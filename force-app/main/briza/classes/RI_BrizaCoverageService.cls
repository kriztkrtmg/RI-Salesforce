/**
 * @description Service class for handling Briza coverage-related operations.
 * This class provides methods to retrieve and update coverage information
 * for insurance quotes through the Briza API integration.
 *
 * @author Christopher Thokar
 */
public class RI_BrizaCoverageService {
    /**
     * @description Retrieves coverage data for a specific quote from the Briza API.
     * This method fetches the coverage layout and questions associated with a quote.
     *
     * @param quoteId The unique identifier of the quote to retrieve coverages for
     * @return RI_BrizaDTO.QuestionnaireDTO containing the coverage layout and questions
     */
    @AuraEnabled
    public static RI_BrizaDTO.QuestionnaireDTO getCoverages(String quoteId) {
        RI_Briza__c settings = RI_BrizaHelper.getCustomSetting();
        String endpoint = settings.Api_Url__c + '/quotes/' + quoteId + '/coverages';
        Map<String, String> headers = RI_BrizaConfig.getHeaders(settings.Api_Key__c);
        HttpResponse response = RI_BrizaCalloutUtility.doGet(endpoint, headers);
        Map<String, Object> responseBody = (Map<String, Object>) JSON.deserializeUntyped(response.getBody());
        return transformResponse(responseBody);
    }

    /**
     * @description Updates coverage information for a specific policy and quote via the Briza API.
     * This method patches the coverage answers and returns the updated quote information.
     *
     * @param policyId The unique identifier of the policy to update
     * @param quoteId The unique identifier of the quote to update
     * @param requestBody Map containing the coverage answers to be updated
     * @return RI_BrizaDTO.ResponseDTO containing the updated quote information
     */
    @AuraEnabled
    public static RI_BrizaDTO.ResponseDTO patchCoverages(
        String policyId,
        String quoteId,
        Map<String, Object> requestBody
    ) {
        Logger.info('RI_BrizaCoverageService.patchCoverages Started:');
        VRNA__Policy__c policy = RI_BrizaHelper.getPolicy(policyId);
        Map<String, Object> payload = new Map<String, Object>();
        payload.put('coverageAnswers', requestBody);
        RI_Briza__c settings = RI_BrizaHelper.getCustomSetting();
        String endpoint = settings.Api_Url__c + '/quotes/' + quoteId;
        Map<String, String> headers = RI_BrizaConfig.getHeaders(settings.Api_Key__c);
        RI_BrizaCalloutUtility.doPatch(endpoint, headers, JSON.serialize(requestBody));
        Logger.info('RI_BrizaCoverageService.patchCoverages Patched:');
        Logger.saveLog();
        return RI_BrizaQuoteService.getQuote(policyId, policy.Briza_ApplicationId__c);
    }

    /**
     * @description Transforms the raw API response into a structured QuestionnaireDTO object.
     * This method extracts the layout and questions from the API response and packages
     * them into a format suitable for the frontend components.
     *
     * @param responseBody The raw response body from the Briza API as a Map
     * @return RI_BrizaDTO.QuestionnaireDTO containing structured layout and questions data
     */
    private static RI_BrizaDTO.QuestionnaireDTO transformResponse(Map<String, Object> responseBody) {
        RI_BrizaDTO.QuestionnaireDTO questionnaireData = new RI_BrizaDTO.QuestionnaireDTO();
        List<Object> layout = (List<Object>) responseBody.get('layout');
        List<Object> questions = (List<Object>) responseBody.get('questions');
        questionnaireData.layout = layout;
        questionnaireData.questions = questions;
        return questionnaireData;
    }
}
