/**
 * HTTP layer for prism-next quote submission, result retrieval, and status polling.
 *
 * Auth: prism-next has not shipped server-side authentication yet, so callouts go out
 * without an Authorization header. When prism-next adds auth, set the header here.
 */
public class RI_RMPrismCalloutHelper {
    static Renegade_Org_Settings__c settings = Renegade_Org_Settings__c.getOrgDefaults();
    static final String QUOTE_PATH = '/prism-next/api/v2/quote/';
    static final String QUOTE_RESULT_PATH = '/prism-next/api/v2/quote/result/{0}';
    static final String QUOTE_RESULT_STATUS_PATH = '/prism-next/api/v2/quote/result/status/{0}';

    /**
     * Submits a quote to prism-next.
     * POST /prism-next/api/v2/quote/
     */
    public static String sendQuote(String payload) {
        String submissionEndpoint = settings.Renegade_Base_URL__c + QUOTE_PATH;
        RI_HttpCalloutUtilityParams wrapper = new RI_HttpCalloutUtilityParams();
        wrapper.setUrlOrNamedCredential(submissionEndpoint);
        wrapper.setHttpBodyTypeEnum(RI_HttpBodyTypeEnum.STRING_TYPE);
        wrapper.setHeaderMap(new Map<String, Object>{ 'Content-Type' => 'application/json' });
        wrapper.payload = payload;
        return (String) RI_HttpCalloutUtility.doPost(wrapper);
    }

    /**
     * Gets full quote results from prism-next.
     * GET /prism-next/api/v2/quote/result/{transactionId}
     */
    public static String getQuoteResult(String transactionId) {
        String endpoint =
            settings.Renegade_Base_URL__c + String.format(QUOTE_RESULT_PATH, new List<Object>{ transactionId });
        RI_HttpCalloutUtilityParams wrapper = new RI_HttpCalloutUtilityParams();
        wrapper.setUrlOrNamedCredential(endpoint);
        wrapper.setHttpBodyTypeEnum(RI_HttpBodyTypeEnum.STRING_TYPE);
        wrapper.setHeaderMap(new Map<String, Object>{ 'Content-Type' => 'application/json' });
        return (String) RI_HttpCalloutUtility.doGet(wrapper);
    }

    /**
     * Gets quote status (lightweight polling check).
     * GET /prism-next/api/v2/quote/result/status/{transactionId}
     */
    public static String getQuoteResultStatus(String transactionId) {
        String endpoint =
            settings.Renegade_Base_URL__c + String.format(QUOTE_RESULT_STATUS_PATH, new List<Object>{ transactionId });
        RI_HttpCalloutUtilityParams wrapper = new RI_HttpCalloutUtilityParams();
        wrapper.setUrlOrNamedCredential(endpoint);
        wrapper.setHttpBodyTypeEnum(RI_HttpBodyTypeEnum.STRING_TYPE);
        wrapper.setHeaderMap(new Map<String, Object>{ 'Content-Type' => 'application/json' });
        return (String) RI_HttpCalloutUtility.doGet(wrapper);
    }
}