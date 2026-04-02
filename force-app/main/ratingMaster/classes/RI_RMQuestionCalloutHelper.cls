/**
 * Cloned from RI_QuestionCalloutServiceHelper for ratingMaster independence.
 * HTTP callout helper for Phoenix question endpoints.
 */
public class RI_RMQuestionCalloutHelper {
    static Renegade_Org_Settings__c settings = Renegade_Org_Settings__c.getOrgDefaults();
    static final String QUESTION_PATH = '/phoenix/api/v2/line-of-business/{0}/questions';
    static final String QUESTIONS_BY_CATEGORY = '/phoenix/api/v2/line-of-business/{0}/categories/{1}/questions?include_answered_questions=true';

    public static String getQuestionsForLobWithPayload(String lobType, String requestPayload) {
        String questionEndpoint = settings.Renegade_Base_URL__c;
        questionEndpoint += String.format(QUESTION_PATH, new List<Object>{ lobType });
        return (String) doPost(questionEndpoint, requestPayload);
    }

    public static String getFollowUpQuestions(String lobType, String requestPayload) {
        String followupEndpoint = settings.Renegade_Base_URL__c;
        followupEndpoint += String.format(QUESTION_PATH, new List<Object>{ lobType });
        followupEndpoint += '/follow-up';
        return (String) doPost(followupEndpoint, requestPayload);
    }

    public static Object getQuestionsByCategory(String lobType, String category, String requestPayload) {
        String questionEndpoint = settings.Renegade_Base_URL__c;
        questionEndpoint += String.format(QUESTIONS_BY_CATEGORY, new List<Object>{ lobType, category });
        return doPost(questionEndpoint, requestPayload);
    }

    private static Object doPost(String url, String request) {
        RI_HttpCalloutUtilityParams wrapper = new RI_HttpCalloutUtilityParams();
        wrapper.setUrlOrNamedCredential(url);
        wrapper.setHttpBodyTypeEnum(RI_HttpBodyTypeEnum.STRING_TYPE);
        wrapper.setHeaderMap(
            new Map<String, Object>{ 'Content-Type' => 'application/json', 'Authorization' => getToken() }
        );
        wrapper.payload = request;
        return RI_HttpCalloutUtility.doPost(wrapper);
    }

    private static String getToken() {
        return 'Bearer ' + RI_RenegadeAuthCalloutService.getTokenForLabel(System.Label.Renegade_Cache_Name);
    }
}
