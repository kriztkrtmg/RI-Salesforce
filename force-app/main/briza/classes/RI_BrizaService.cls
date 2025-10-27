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

    /**
     * @description Retrieves all available underwriters from the Briza API.
     *
     * @return List<RI_BrizaDTO.UnderwriterDTO> List of underwriters
     *
     * @throws CalloutException If the HTTP request fails or returns an error response
     */
    public static List<RI_BrizaDTO.UnderwriterDTO> getUnderwriters() {
        RI_Briza__c settings = RI_BrizaHelper.getCustomSetting();
        String endpoint = settings.Api_Url__c + '/underwriters';
        Map<String, String> headers = RI_BrizaConfig.getHeaders(settings.Api_Key__c);
        HttpResponse response = RI_BrizaCalloutUtility.doGet(endpoint, headers);
        RI_BrizaDTO.UnderwriterResponseDTO responseBody = (RI_BrizaDTO.UnderwriterResponseDTO) JSON.deserialize(
            response.getBody(),
            RI_BrizaDTO.UnderwriterResponseDTO.class
        );
        return responseBody.data;
    }

    /**
     * @description Retrieves all credentials for a specific brokerage from the Briza API.
     *
     * @param brokerageId The ID of the brokerage to retrieve credentials for
     * @return List<RI_BrizaDTO.CredentialDTO> List of credentials
     *
     * @throws CalloutException If the HTTP request fails or returns an error response
     */
    public static List<RI_BrizaDTO.CredentialDTO> getCredentials(String brokerageId) {
        RI_Briza__c settings = RI_BrizaHelper.getCustomSetting();
        String endpoint = settings.Api_Url__c + '/brokerages/' + brokerageId + '/credentials';
        Map<String, String> headers = RI_BrizaConfig.getHeaders(settings.Api_Key__c);
        HttpResponse response = RI_BrizaCalloutUtility.doGet(endpoint, headers);
        RI_BrizaDTO.CredentialResponseDTO responseBody = (RI_BrizaDTO.CredentialResponseDTO) JSON.deserialize(
            response.getBody(),
            RI_BrizaDTO.CredentialResponseDTO.class
        );
        return responseBody.data;
    }

    // /**
    //  * @description Creates a new brokerage in Briza and updates the user record with the new ID.
    //  *
    //  * @param user The user record to create the brokerage for
    //  * @return String The brokerage ID for the new brokerage
    //  */
    // public static String createBrokerage(User user) {
    //     try {
    //         Logger.info('RI_BrizaService.createBrokerage Started:');
    //         String nationalProducerNumber = RI_BrizaUserHelper.getNationalProducerNumber(user);
    //         RI_Briza__c settings = RI_BrizaHelper.getCustomSetting();
    //         String endpoint = settings.Api_Url__c + '/brokerages';
    //         Map<String, String> headers = RI_BrizaConfig.getHeaders(settings.Api_Key__c);
    //         Map<String, String> requestBody = new Map<String, String>{
    //             'name' => user.Name,
    //             'email' => user.Email,
    //             'number' => nationalProducerNumber
    //         };
    //         HttpResponse response = RI_BrizaCalloutUtility.doPost(endpoint, headers, JSON.serialize(requestBody));
    //         Map<String, Object> responseBody = (Map<String, Object>) JSON.deserializeUntyped(response.getBody());
    //         String brokerageId = (String) responseBody.get('id');
    //         RI_BrizaUserHelper.updateUser(user.Id, new Map<String, Object>{ 'Briza_BrokerageId__c' => brokerageId });
    //         Logger.info('RI_BrizaService.createBrokerage Ended:');
    //         Logger.saveLog();
    //         return brokerageId;
    //     } catch (Exception e) {
    //         Logger.error('RI_BrizaService.createBrokerage Error: ' + e.getMessage());
    //         Logger.saveLog();
    //         throw RI_BrizaCalloutUtility.throwException(e.getMessage());
    //     }
    // }

    /**
     * @description Updates a credential for a specific brokerage from the Briza API.
     *
     * @param brokerageId The ID of the brokerage to update the credential for
     * @param credentialId The ID of the credential to update
     * @param requestBody The request body containing the credentials to update
     * @return Boolean True if the credential was updated successfully, false otherwise
     */
    public static Boolean updateCredential(String brokerageId, String credentialId, Map<String, Object> requestBody) {
        try {
            Logger.info('RI_BrizaService.updateCredential Started:');
            RI_Briza__c settings = RI_BrizaHelper.getCustomSetting();
            String endpoint = settings.Api_Url__c + '/brokerages/' + brokerageId + '/credentials/' + credentialId;
            Map<String, String> headers = RI_BrizaConfig.getHeaders(settings.Api_Key__c);

            // Clean the request body by removing carrier-specific fields that shouldn't be sent to API
            Map<String, Object> cleanedRequestBody = cleanRequestBody(requestBody);

            RI_BrizaCalloutUtility.doPatch(endpoint, headers, JSON.serialize(cleanedRequestBody));
            Logger.info('RI_BrizaService.updateCredential Completed:');
            Logger.saveLog();
            return true;
        } catch (Exception e) {
            Logger.error('RI_BrizaService.updateCredential Error: ' + e.getMessage());
            Logger.saveLog();
            throw RI_BrizaCalloutUtility.throwException(e.getMessage());
        }
    }

    /**
     * @description Deletes a credential for a specific brokerage from the Briza API.
     *
     * @param brokerageId The ID of the brokerage to delete the credential for
     * @param credentialId The ID of the credential to delete
     * @return Boolean True if the credential was deleted successfully, false otherwise
     */
    public static Boolean deleteCredential(String brokerageId, String credentialId) {
        try {
            Logger.info('RI_BrizaService.deleteCredential Started:');
            RI_Briza__c settings = RI_BrizaHelper.getCustomSetting();
            String endpoint = settings.Api_Url__c + '/brokerages/' + brokerageId + '/credentials/' + credentialId;
            Map<String, String> headers = RI_BrizaConfig.getHeaders(settings.Api_Key__c);
            RI_BrizaCalloutUtility.doDelete(endpoint, headers);
            Logger.info('RI_BrizaService.deleteCredential Completed:');
            Logger.saveLog();
            return true;
        } catch (Exception e) {
            Logger.error('RI_BrizaService.deleteCredential Error: ' + e.getMessage());
            Logger.saveLog();
            throw RI_BrizaCalloutUtility.throwException(e.getMessage());
        }
    }

    /**
     * @description Creates a new credential for a specific brokerage from the Briza API.
     *
     * @param brokerageId The ID of the brokerage to create the credential for
     * @param requestBody The request body containing the credentials to create
     * @return Boolean True if the credential was created successfully, false otherwise
     */
    public static Boolean createCredential(String brokerageId, Map<String, Object> requestBody) {
        try {
            Logger.info('RI_BrizaService.createCredential Started:');
            RI_Briza__c settings = RI_BrizaHelper.getCustomSetting();
            String endpoint = settings.Api_Url__c + '/brokerages/' + brokerageId + '/credentials';
            Map<String, String> headers = RI_BrizaConfig.getHeaders(settings.Api_Key__c);

            // Clean the request body by removing carrier-specific fields that shouldn't be sent to API
            Map<String, Object> cleanedRequestBody = cleanRequestBody(requestBody);

            RI_BrizaCalloutUtility.doPost(endpoint, headers, JSON.serialize(cleanedRequestBody));
            Logger.info('RI_BrizaService.createCredential Completed:');
            Logger.saveLog();
            return true;
        } catch (Exception e) {
            Logger.error('RI_BrizaService.createCredential Error: ' + e.getMessage());
            Logger.saveLog();
            throw RI_BrizaCalloutUtility.throwException(e.getMessage());
        }
    }

    /**
     * @description Cleans the request body by removing carrier-specific fields that shouldn't be sent to the Briza API.
     * This method removes fields like 'underwriterSlug' and 'underwriterId' which are used internally
     * for carrier identification but are not expected by the Briza API.
     *
     * @param requestBody The original request body containing all fields
     * @return Map<String, Object> Cleaned request body with only API-expected fields
     */
    private static Map<String, Object> cleanRequestBody(Map<String, Object> requestBody) {
        Map<String, Object> cleanedBody = new Map<String, Object>(requestBody);

        // Remove carrier identification fields that shouldn't be sent to API
        cleanedBody.remove('underwriterSlug');

        return cleanedBody;
    }
}
