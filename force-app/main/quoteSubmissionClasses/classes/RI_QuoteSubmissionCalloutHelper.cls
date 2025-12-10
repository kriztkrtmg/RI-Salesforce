/**
 * @description This class will handle generating and posting requests for quote submission.
 *              It should not care what data is going in or out, it only builds and sends
 *              requests.
 * @author Tridev Rai
 * @group Quote Submission
 */
public class RI_QuoteSubmissionCalloutHelper {
    static Renegade_Org_Settings__c settings = Renegade_Org_Settings__c.getOrgDefaults();
    static final String QUOTE_PATH = '/prism/api/v2/quote/{0}?uid={1}';
    static final String QUOTE_RESULT_PATH = '/prism/api/v2/quote/result/{0}';
    static final String QUOTE_RESULT_STATUS_PATH = '/prism/api/v2/quote/result/status/{0}';

    /**
     * @description Sends a quote submission request
     * @param lobType The line of business type
     * @param payload The JSON payload for the quote submission
     * @return String The response from the quote submission
     */
    public static String sendQuote(String lobType, String payload) {
        String submissionEndpoint =
            settings.Renegade_Base_URL__c +
            String.format(QUOTE_PATH, new List<Object>{ lobType, UserInfo.getUserId() });
        RI_HttpCalloutUtilityParams wrapper = new RI_HttpCalloutUtilityParams();
        wrapper.setUrlOrNamedCredential(submissionEndpoint);
        wrapper.setHttpBodyTypeEnum(RI_HttpBodyTypeEnum.STRING_TYPE);
        wrapper.setHeaderMap(
            new Map<String, Object>{ 'Content-Type' => 'application/json', 'Authorization' => getToken() }
        );
        wrapper.payload = payload;
        return (String) RI_HttpCalloutUtility.doPost(wrapper);
    }

    /**
     * @description Retrieves the result of a quote submission
     * @param transactionId The transaction ID of the quote submission
     * @return String The quote result response
     */
    public static String getQuoteResult(String transactionId) {
        String quoteResultEndpoint =
            settings.Renegade_Base_URL__c + String.format(QUOTE_RESULT_PATH, new List<Object>{ transactionId });
        RI_HttpCalloutUtilityParams wrapper = new RI_HttpCalloutUtilityParams();
        wrapper.setUrlOrNamedCredential(quoteResultEndpoint);
        wrapper.setHttpBodyTypeEnum(RI_HttpBodyTypeEnum.STRING_TYPE);
        wrapper.setHeaderMap(
            new Map<String, Object>{ 'Content-Type' => 'application/json', 'Authorization' => getToken() }
        );
        return (String) RI_HttpCalloutUtility.doGet(wrapper);
    }

    /**
     * @description Retrieves the status of a quote submission result
     * @param transactionId The transaction ID of the quote submission
     * @return String The quote result status response
     */
    public static String getQuoteResultStatus(String transactionId) {
        String quoteResultEndpoint =
            settings.Renegade_Base_URL__c + String.format(QUOTE_RESULT_STATUS_PATH, new List<Object>{ transactionId });
        RI_HttpCalloutUtilityParams wrapper = new RI_HttpCalloutUtilityParams();
        wrapper.setUrlOrNamedCredential(quoteResultEndpoint);
        wrapper.setHttpBodyTypeEnum(RI_HttpBodyTypeEnum.STRING_TYPE);
        wrapper.setHeaderMap(
            new Map<String, Object>{ 'Content-Type' => 'application/json', 'Authorization' => getToken() }
        );
        return (String) RI_HttpCalloutUtility.doGet(wrapper);
    }

    /**
     * @description Returns the Bearer token for Renegade API authentication
     * @return The Bearer token string
     */
    static String getToken() {
        return 'Bearer ' + RI_RenegadeAuthCalloutService.getTokenForLabel(System.Label.Renegade_Cache_Name);
    }
}
