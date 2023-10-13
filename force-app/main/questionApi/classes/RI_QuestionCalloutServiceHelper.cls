public class RI_QuestionCalloutServiceHelper {
    static Renegade_Org_Settings__c settings = Renegade_Org_Settings__c.getOrgDefaults();
    static final String QUESTION_PATH = '/phoenix/api/v2/line-of-business/{0}/questions';
    static final String QUESTIONS_BY_CATEGORY = '/phoenix/api/v2/line-of-business/{0}/categories/{1}/questions?include_answered_questions=true';


    //Get questions as massive list based on line of business
    public static String getQuestionsForLobWithPayload(String lobType, String requestPayload){
        String questionEndpoint = settings.Renegade_Base_URL__c;
        questionEndpoint += String.format(QUESTION_PATH, new List<Object>{lobType});
        return getQuestions(questionEndpoint, requestPayload);
    }

    //Get follow up questions based on line of business
    public static String getFollowUpQuestions(String lobType, String requestPayload){
        String followupEndpoint = settings.Renegade_Base_URL__c;
        followupEndpoint += String.format(QUESTION_PATH, new List<Object>{lobType});
        followupEndpoint += '/follow-up';
        return getQuestions(followupEndpoint, requestPayload);
    }

    //Get questions as list based on the line of business filtered by category 
    public static String getQuestionsByCategory(String lobType, String category, String requestPayload){
        String questionEndpoint = settings.Renegade_Base_URL__c;
        questionEndpoint += String.format(QUESTIONS_BY_CATEGORY, new List<Object>{lobType, category});
        return getQuestions(questionEndpoint, requestPayload);
    }

    static String getQuestions(String url, String request){
        RI_HttpCalloutUtilityParams wrapper = new RI_HttpCalloutUtilityParams();
        //wrapper.setErrorHandlerInterfaceImplName('RI_QuestionCalloutErrorHandlerImpl'); Removed for the time being this needs to be reworked.
        wrapper.setUrlOrNamedCredential(url);
        wrapper.setHttpBodyTypeEnum(RI_HttpBodyTypeEnum.STRING_TYPE);
        wrapper.setHeaderMap(new Map<String, Object>{
            'Authorization' => getToken(),
            'Content-Type' => 'application/json'
        });
        wrapper.payload = request;
	    return (String) RI_HttpCalloutUtility.doPost(wrapper);
    }
    
    static String getToken(){
        return 'Bearer ' + RI_ RenegadeAuthCalloutService.getTokenForLabel(System.Label.Renegade_Cache_Name);
    }
}
