public class RI_QuestionCalloutServiceHelper {
	static Renegade_Org_Settings__c settings = Renegade_Org_Settings__c.getOrgDefaults();
	static final String QUESTION_PATH = '/phoenix/api/v2/line-of-business/{0}/questions';
	
	//@TODO remove this after analyzing how we can send validation request from LWC directly.
	//static final String QUESTIONS_BY_CATEGORY = '/phoenix/api/v2/line-of-business/{0}/categories/{1}/questions?include_answered_questions=true&validate=true';
	
	static final String QUESTIONS_BY_CATEGORY = '/phoenix/api/v2/line-of-business/{0}/categories/{1}/questions?include_answered_questions=true';
	static final String VALIDATE_API = '/phoenix/api/v1/{0}/validations';

	//Get questions as massive list based on line of business
	public static String getQuestionsForLobWithPayload(String lobType, String requestPayload) {
		String questionEndpoint = settings.Renegade_Base_URL__c;
		questionEndpoint += String.format(QUESTION_PATH, new List<Object>{ lobType });
		return (String) getQuestions(questionEndpoint, requestPayload);
	}

	//Get follow up questions based on line of business
	public static String getFollowUpQuestions(String lobType, String requestPayload) {
		String followupEndpoint = settings.Renegade_Base_URL__c;
		followupEndpoint += String.format(QUESTION_PATH, new List<Object>{ lobType });
		followupEndpoint += '/follow-up';
		return (String) getQuestions(followupEndpoint, requestPayload);
	}

	/**
	 * validates user answers to questions based on the line of business against a set of rules or constraints.
	 * It takes a quote request and a category as input, sends a validation request to an external service (Phoenix API),
	 * and returns a list of validation error messages for any invalid answers.
	 */
	public static Object validateAnswers(String lobType, String category, String requestPayload) {
		
		String phoenixBaseUrl = settings.Renegade_Base_URL__c;
		phoenixBaseUrl += String.format(VALIDATE_API, new List<Object>{ lobType });
		
		RI_HttpCalloutUtilityParams wrapper = new RI_HttpCalloutUtilityParams();
		wrapper.setUrlOrNamedCredential(phoenixBaseUrl);
		wrapper.setHttpBodyTypeEnum(RI_HttpBodyTypeEnum.STRING_TYPE);
		wrapper.setHeaderMap(new Map<String, Object>{ 
			'Content-Type' => 'application/json',
			'Authorization' => getToken()
		});
		wrapper.payload = requestPayload;
		return RI_HttpCalloutUtility.doPost(wrapper);
	}

	//Get questions as list based on the line of business filtered by category
	public static Object getQuestionsByCategory(String lobType, String category, String requestPayload) {
		String questionEndpoint = settings.Renegade_Base_URL__c;
		questionEndpoint += String.format(QUESTIONS_BY_CATEGORY, new List<Object>{ lobType, category });
		return getQuestions(questionEndpoint, requestPayload);
	}

	static Object getQuestions(String url, String request) {
		RI_HttpCalloutUtilityParams wrapper = new RI_HttpCalloutUtilityParams();
		//wrapper.setErrorHandlerInterfaceImplName('RI_QuestionCalloutErrorHandlerImpl'); Removed for the time being this needs to be reworked.
		wrapper.setUrlOrNamedCredential(url);
		wrapper.setHttpBodyTypeEnum(RI_HttpBodyTypeEnum.STRING_TYPE);
		wrapper.setHeaderMap(new Map<String, Object>{ 
			'Content-Type' => 'application/json',
			'Authorization' => getToken()
		});
		wrapper.payload = request;
		return RI_HttpCalloutUtility.doPost(wrapper);
	}

	static String getToken() {
		return 'Bearer ' + RI_RenegadeAuthCalloutService.getTokenForLabel(System.Label.Renegade_Cache_Name);
	}
}
