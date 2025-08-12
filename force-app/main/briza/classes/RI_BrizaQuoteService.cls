/**
 * @description Service class for handling Briza quote operations including creating quotes,
 *              retrieving quotes, and processing quote responses with carrier information.
 *              This class integrates with the Briza API to manage insurance quote workflows.
 * @author Christopher Thokar
 */
public class RI_BrizaQuoteService {
    /**
     * @description Creates a new quote in the Briza system and updates the policy record
     *              to reflect that a quote has been created. This method performs the quote
     *              creation callout, retrieves the created quote, and then updates the policy
     *              record with the quote creation status.
     * @param policyId The Salesforce ID of the policy record to update
     * @param applicationId The Briza application ID associated with the quote
     * @return RI_BrizaDTO.ResponseDTO The response containing quote data and policy header information
     * @throws RI_BrizaCalloutUtility.BrizaException If there are issues with API callouts or data processing
     */
    public static RI_BrizaDTO.ResponseDTO createQuote(String policyId, String applicationId) {
        try {
            Logger.info('RI_BrizaQuoteService.createQuote Started:');
            RI_Briza__c settings = RI_BrizaHelper.getCustomSetting();
            String endpoint = settings.Api_Url__c + '/quotes';
            Map<String, String> headers = RI_BrizaConfig.getHeaders(settings.Api_Key__c);
            Map<String, Object> requestBody = new Map<String, Object>{ 'applicationId' => applicationId };
            // POST quote - response not needed, only success/failure matters
            RI_BrizaCalloutUtility.doPost(endpoint, headers, JSON.serialize(requestBody));
            // Make the getQuote callout BEFORE the DML operation
            RI_BrizaDTO.ResponseDTO quoteResponse = getQuote(policyId, applicationId);
            Decimal numberOfRequotes = calculateNumberOfRequotes(policyId);
            // Now perform the DML operation after all callouts are complete
            Map<String, Object> fieldsToUpdate = new Map<String, Object>{
                'Briza_IsQuoteCreated__c' => true,
                'Briza_IsApplicationPatched__c' => true,
                'Number_of_Requote__c' => numberOfRequotes + 1
            };
            RI_BrizaHelper.updatePolicy(policyId, fieldsToUpdate);
            Logger.info('RI_BrizaQuoteService.createQuote Ended:');
            Logger.saveLog();
            return quoteResponse;
        } catch (Exception e) {
            Logger.error('Error creating quote', e);
            Logger.saveLog();
            throw RI_BrizaCalloutUtility.throwException(e.getMessage());
        }
    }

    /**
     * @description Calculates the number of requotes for a specific policy.
     * @param policyId The Salesforce ID of the policy record to calculate the number of requotes for
     * @return Integer The number of requotes for the policy
     */
    private static Decimal calculateNumberOfRequotes(String policyId) {
        Decimal numberOfRequotes = 0;
        VRNA__Policy__c policy = RI_BrizaHelper.getPolicy(policyId);
        if (policy.Number_of_Requote__c != null && policy.Number_of_Requote__c > 0) {
            numberOfRequotes = policy.Number_of_Requote__c;
        }
        return numberOfRequotes;
    }

    /**
     * @description Retrieves quote information from the Briza API for a specific application.
     *              This method is Lightning Component enabled and can be called from the UI.
     *              The response includes enriched quote data with carrier names and pre-application answers.
     * @param policyId The Salesforce ID of the policy record for retrieving pre-application answers
     * @param applicationId The Briza application ID to retrieve quotes for
     * @return RI_BrizaDTO.ResponseDTO The response containing quote data, carrier information, and policy header
     * @throws CalloutException If the API request fails
     * @throws JSONException If there are issues deserializing the response
     */
    @AuraEnabled
    public static RI_BrizaDTO.ResponseDTO getQuote(String policyId, String applicationId) {
        Logger.info('RI_BrizaQuoteService.getQuote Started:');
        RI_Briza__c settings = RI_BrizaHelper.getCustomSetting();
        String endpoint = settings.Api_Url__c + '/quotes/?applicationId=' + applicationId;
        Map<String, String> headers = RI_BrizaConfig.getHeaders(settings.Api_Key__c);
        HttpResponse response = RI_BrizaCalloutUtility.doGet(endpoint, headers);
        RI_BrizaDTO.QuoteResponseDTO responseBody = (RI_BrizaDTO.QuoteResponseDTO) JSON.deserialize(
            response.getBody(),
            RI_BrizaDTO.QuoteResponseDTO.class
        );
        RI_BrizaDTO.ResponseDTO methodResponse = new RI_BrizaDTO.ResponseDTO();
        methodResponse.quotes = fillCarrierName(responseBody);
        methodResponse.processType = 'quote';
        methodResponse.policyHeader = RI_BrizaHelper.getPreApplicationAnswers(policyId);
        RI_BrizaQuoteResponse.saveQuoteResponse(policyId, applicationId, methodResponse.quotes);
        Logger.info('RI_BrizaQuoteService.getQuote Ended:');
        Logger.saveLog();
        return methodResponse;
    }

    /**
     * @description Enriches quote response data by adding carrier names to each quote based
     *              on the product ID. This method maps product IDs to their corresponding
     *              carrier/underwriter names for display purposes.
     * @param quoteResponse The quote response object containing quotes to be enriched
     * @return RI_BrizaDTO.QuoteResponseDTO The same quote response object with carrier names populated
     * @see RI_BrizaService.getProductUnderwriters() for the mapping logic
     */
    private static RI_BrizaDTO.QuoteResponseDTO fillCarrierName(RI_BrizaDTO.QuoteResponseDTO quoteResponse) {
        Map<String, String> productUnderwriters = RI_BrizaService.getProductUnderwriters();
        for (RI_BrizaDTO.QuoteDTO quote : quoteResponse.data) {
            quote.carrierName = productUnderwriters.get(quote.productId);
        }
        return quoteResponse;
    }
}
