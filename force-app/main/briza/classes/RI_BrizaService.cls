/**
 * @description Service class for handling Briza API integrations and data transformations.
 * This class provides methods for interacting with the Briza platform to retrieve
 * business classes, product information, and transform API responses into DTOs.
 *
 * @author Christopher Thokar
 */
public class RI_BrizaService {
    /**
     * @description Transforms a Briza API response body into a structured ApplicationDTO object.
     * This method extracts key information from the response including application ID,
     * questionnaire data (layout and questions), and answers.
     *
     * @param responseBody Map containing the raw API response data from Briza
     * @return RI_BrizaDTO.ApplicationDTO Structured application data containing questionnaire and answers
     */
    public static RI_BrizaDTO.ApplicationDTO transformResponse(Map<String, Object> responseBody) {
        RI_BrizaDTO.ApplicationDTO applicationData = new RI_BrizaDTO.ApplicationDTO();
        RI_BrizaDTO.QuestionnaireDTO questionnaireData = new RI_BrizaDTO.QuestionnaireDTO();

        String id = (String) responseBody.get('id');
        Map<String, Object> questionnaire = (Map<String, Object>) responseBody.get('questionnaire');
        List<Object> layout = (List<Object>) questionnaire.get('layout');
        List<Object> questions = (List<Object>) questionnaire.get('questions');
        Map<String, Object> answers = (Map<String, Object>) responseBody.get('answers');

        questionnaireData.layout = layout;
        questionnaireData.questions = questions;
        applicationData.id = id;
        applicationData.questionnaire = questionnaireData;
        applicationData.answers = answers;

        return applicationData;
    }

    /**
     * @description Retrieves business classes from the Briza API based on a specific product type.
     * Makes an HTTP GET request to the Briza business-classes endpoint and returns
     * the parsed response as a BusinessClassResponseDTO.
     *
     * @param productTypeSlug String identifier for the specific product type to query
     * @return RI_BrizaDTO.BusinessClassResponseDTO Response containing available business classes
     *
     * @throws CalloutException If the HTTP request fails or returns an error response
     */
    public static RI_BrizaDTO.BusinessClassResponseDTO getBusinessClasses(String productTypeSlug) {
        RI_Briza__c settings = RI_BrizaHelper.getCustomSetting();
        String endpoint = settings.Api_Url__c + '/business-classes?productTypeSlug=' + productTypeSlug;
        Map<String, String> headers = RI_BrizaConfig.getHeaders(settings.Api_Key__c);
        HttpResponse response = RI_BrizaCalloutUtility.doGet(endpoint, headers);
        RI_BrizaDTO.BusinessClassResponseDTO responseData = (RI_BrizaDTO.BusinessClassResponseDTO) JSON.deserialize(
            response.getBody(),
            RI_BrizaDTO.BusinessClassResponseDTO.class
        );
        return responseData;
    }

    /**
     * @description Retrieves workers compensation class codes by state from the Briza API.
     * This method is currently commented out but would fetch state-specific workers
     * compensation class codes when implemented.
     *
     * @param stateCode String representing the state code (e.g., 'CA', 'NY')
     * @return Map<String, Object> Map containing workers compensation class codes for the specified state
     */
    // public static Map<String, Object> getWorkersCompensationClassCodesByState(String stateCode) {
    //     RI_Briza__c settings = RI_BrizaHelper.getCustomSetting();
    //     String endpoint = settings.Api_Url__c + '/workers-compensation-class-codes/?state=' + stateCode;
    //     Map<String, String> headers = RI_BrizaConfig.getHeaders(settings.Api_Key__c);
    //     HttpResponse response = RI_BrizaCalloutUtility.doGet(endpoint, headers);
    //     Map<String, Object> responseBody = (Map<String, Object>) JSON.deserializeUntyped(response.getBody());
    //     Map<String, Object> result = new Map<String, Object>();
    //     result.put(stateCode, responseBody.get('data'));
    //     return result;
    // }

    /**
     * @description Retrieves all available products and their associated underwriter information
     * from the Briza API. Creates a mapping between product IDs and underwriter slugs
     * for easy lookup and reference.
     *
     * @return Map<String, String> Map where keys are product IDs and values are underwriter slugs
     *
     * @throws CalloutException If the HTTP request fails or returns an error response
     * @throws JSONException If the response cannot be properly deserialized
     */
    public static Map<String, String> getProductUnderwriters() {
        RI_Briza__c settings = RI_BrizaHelper.getCustomSetting();
        String endpoint = settings.Api_Url__c + '/products';
        Map<String, String> headers = RI_BrizaConfig.getHeaders(settings.Api_Key__c);
        HttpResponse response = RI_BrizaCalloutUtility.doGet(endpoint, headers);
        RI_BrizaDTO.ProductResponseDTO responseBody = (RI_BrizaDTO.ProductResponseDTO) JSON.deserialize(
            response.getBody(),
            RI_BrizaDTO.ProductResponseDTO.class
        );
        Map<String, String> products = new Map<String, String>();
        for (RI_BrizaDTO.ProductDTO product : responseBody.data) {
            products.put(product.id, product.underwriterSlug);
        }
        return products;
    }
}
