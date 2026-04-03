/**
 * Cloned from RI_QuoteSubmissionCalloutHelper for ratingMaster independence.
 * HTTP layer for Prism quote submission, result retrieval, and status polling.
 */
public class RI_RMPrismCalloutHelper {
    static Renegade_Org_Settings__c settings = Renegade_Org_Settings__c.getOrgDefaults();
    static final String QUOTE_PATH = '/prism/api/v2/quote/{0}?uid={1}';
    static final String QUOTE_RESULT_PATH = '/prism/api/v2/quote/result/{0}';
    static final String QUOTE_RESULT_STATUS_PATH = '/prism/api/v2/quote/result/status/{0}';

    /**
     * Submits a quote to Prism.
     * POST /prism/api/v2/quote/{lobType}?uid={salesforceUserId}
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
     * Gets full quote results from Prism.
     * GET /prism/api/v2/quote/result/{transactionId}
     */
    public static String getQuoteResult(String transactionId) {
        String endpoint =
            settings.Renegade_Base_URL__c + String.format(QUOTE_RESULT_PATH, new List<Object>{ transactionId });
        RI_HttpCalloutUtilityParams wrapper = new RI_HttpCalloutUtilityParams();
        wrapper.setUrlOrNamedCredential(endpoint);
        wrapper.setHttpBodyTypeEnum(RI_HttpBodyTypeEnum.STRING_TYPE);
        wrapper.setHeaderMap(
            new Map<String, Object>{ 'Content-Type' => 'application/json', 'Authorization' => getToken() }
        );
        return (String) RI_HttpCalloutUtility.doGet(wrapper);
    }

    /**
     * Gets quote status (lightweight polling check).
     * GET /prism/api/v2/quote/result/status/{transactionId}
     */
    public static String getQuoteResultStatus(String transactionId) {
        String endpoint =
            settings.Renegade_Base_URL__c + String.format(QUOTE_RESULT_STATUS_PATH, new List<Object>{ transactionId });
        RI_HttpCalloutUtilityParams wrapper = new RI_HttpCalloutUtilityParams();
        wrapper.setUrlOrNamedCredential(endpoint);
        wrapper.setHttpBodyTypeEnum(RI_HttpBodyTypeEnum.STRING_TYPE);
        wrapper.setHeaderMap(
            new Map<String, Object>{ 'Content-Type' => 'application/json', 'Authorization' => getToken() }
        );
        return (String) RI_HttpCalloutUtility.doGet(wrapper);
    }

    private static String getToken() {
        return 'Bearer ' + RI_RenegadeAuthCalloutService.getTokenForLabel(System.Label.Renegade_Cache_Name);
    }
}
