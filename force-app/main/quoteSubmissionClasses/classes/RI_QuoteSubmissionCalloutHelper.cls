/**
 * Name: RI_QuoteSubmissionCalloutHelper
 * Description: This class will handle generating and posting requests for quote submission.
 *              It should not care what data is going in or out, it only builds and sends
 *              requests.
 */
public class RI_QuoteSubmissionCalloutHelper {
    static Renegade_Org_Settings__c settings = Renegade_Org_Settings__c.getOrgDefaults();
    static final String QUOTE_PATH = '/prism/api/v2/quote/{0}?uid={1}';
    static final String QUOTE_RESULT_PATH = '/prism/api/v2/quote/result/{0}';
    static final String QUOTE_RESULT_STATUS_PATH = '/prism/api/v2/quote/result/status/{0}';
    
    public static String sendQuote(String lobType, String payload){
        String submissionEndpoint = settings.Renegade_Base_URL__c + String.format(QUOTE_PATH, new List<Object>{lobType, UserInfo.getUserId()});
        RI_HttpCalloutUtilityParams wrapper = new RI_HttpCalloutUtilityParams();
        wrapper.setUrlOrNamedCredential(submissionEndpoint);
        wrapper.setHttpBodyTypeEnum(RI_HttpBodyTypeEnum.STRING_TYPE);
        wrapper.setHeaderMap(new Map<String, Object>{
            'Authorization' => getToken(),
            'Content-Type' => 'application/json'
        });
        wrapper.payload = payload;
	    return (String) RI_HttpCalloutUtility.doPost(wrapper);
    }

    public static String getQuoteResult(String transactionId){
        String quoteResultEndpoint = settings.Renegade_Base_URL__c + String.format(QUOTE_RESULT_PATH, new List<Object>{transactionId});
        RI_HttpCalloutUtilityParams wrapper = new RI_HttpCalloutUtilityParams();
        wrapper.setUrlOrNamedCredential(quoteResultEndpoint);
        wrapper.setHttpBodyTypeEnum(RI_HttpBodyTypeEnum.STRING_TYPE);
        wrapper.setHeaderMap(new Map<String, Object>{
            'Authorization' => getToken(),
            'Content-Type' => 'application/json'
        });
	    return (String) RI_HttpCalloutUtility.doGet(wrapper);
    }

    public static String getQuoteResultStatus(String transactionId) {
        String quoteResultEndpoint = settings.Renegade_Base_URL__c + String.format(QUOTE_RESULT_STATUS_PATH, new List<Object>{transactionId});
        RI_HttpCalloutUtilityParams wrapper = new RI_HttpCalloutUtilityParams();
        wrapper.setUrlOrNamedCredential(quoteResultEndpoint);
        wrapper.setHttpBodyTypeEnum(RI_HttpBodyTypeEnum.STRING_TYPE);
        wrapper.setHeaderMap(new Map<String, Object>{
            'Authorization' => getToken(),
            'Content-Type' => 'application/json'
        });
        return (String) RI_HttpCalloutUtility.doGet(wrapper);
    }

    static String getToken(){
        return 'Bearer ' + RI_ RenegadeAuthCalloutService.getTokenForLabel(System.Label.Renegade_Cache_Name);
    }
}
