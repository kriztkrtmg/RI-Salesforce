/**
 * Cloned from RI_QuestionCalloutServiceHelper for ratingMaster independence.
 * HTTP callout helper for Phoenix question endpoints.
 *
 * Auth: attaches Bearer token from RI_Auth0TokenService. On a 401 response,
 * forces a token refresh and retries the request once before surfacing the
 * failure.
 */
public class RI_RMQuestionCalloutHelper {
    static Renegade_Org_Settings__c settings = Renegade_Org_Settings__c.getOrgDefaults();
    static final String QUESTION_PATH = '/phoenix/api/v2/line-of-business/{0}/questions';
    static final String QUESTIONS_BY_CATEGORY = '/phoenix/api/v2/line-of-business/{0}/categories/{1}/questions?include_answered_questions=true';
    static final String VALIDATE_API = '/phoenix/api/v1/{0}/validations';

    static final String SERVICE_KEY = 'Phoenix';
    static final Integer HTTP_UNAUTHORIZED = 401;
    static final Integer HTTP_TIMEOUT_MS = 120000;

    public static String getQuestionsForLobWithPayload(String lobType, String requestPayload) {
        String questionEndpoint = settings.Renegade_Base_URL__c;
        questionEndpoint += String.format(QUESTION_PATH, new List<Object>{ lobType });
        return doPost(questionEndpoint, requestPayload);
    }

    public static String getFollowUpQuestions(String lobType, String requestPayload) {
        String followupEndpoint = settings.Renegade_Base_URL__c;
        followupEndpoint += String.format(QUESTION_PATH, new List<Object>{ lobType });
        followupEndpoint += '/follow-up';
        return doPost(followupEndpoint, requestPayload);
    }

    public static Object getQuestionsByCategory(String lobType, String category, String requestPayload) {
        String questionEndpoint = settings.Renegade_Base_URL__c;
        questionEndpoint += String.format(QUESTIONS_BY_CATEGORY, new List<Object>{ lobType, category });
        return doPost(questionEndpoint, requestPayload);
    }

    /**
     * Posts answers to Phoenix `/phoenix/api/v1/{lob}/validations`. Phoenix evaluates the
     * `validationCondition` rules attached to each question and returns one element per
     * failed answer (deserializable as List<RI_RMValidationFailedMessage>); a 200 with an
     * empty array means all answers are valid. Payload must NOT include
     * carriers[].agentCredential — caller is expected to strip via
     * RI_RMPayloadBuilderHelper.stripAgentCredentials before calling.
     */
    public static String validateAnswers(String lobType, String requestPayload) {
        String endpoint = settings.Renegade_Base_URL__c;
        endpoint += String.format(VALIDATE_API, new List<Object>{ lobType });
        return doPost(endpoint, requestPayload);
    }

    private static String doPost(String endpoint, String body) {
        String token = RI_Auth0TokenService.getToken(SERVICE_KEY);
        HttpResponse res = sendOnce(endpoint, body, token);

        if (res.getStatusCode() == HTTP_UNAUTHORIZED) {
            String freshToken = RI_Auth0TokenService.getTokenForceRefresh(SERVICE_KEY);
            res = sendOnce(endpoint, body, freshToken);
        }

        if (res.getStatusCode() < 200 || res.getStatusCode() >= 300) {
            throw new CalloutException(
                'Phoenix question API error: ' + res.getStatusCode() + ' - ' + res.getBody()
            );
        }
        return res.getBody();
    }

    private static HttpResponse sendOnce(String endpoint, String body, String token) {
        HttpRequest req = new HttpRequest();
        req.setMethod('POST');
        req.setEndpoint(endpoint);
        req.setHeader('Content-Type', 'application/json');
        req.setHeader('Authorization', 'Bearer ' + token);
        req.setTimeout(HTTP_TIMEOUT_MS);
        if (String.isNotBlank(body)) {
            req.setBody(body);
        }
        return new Http().send(req);
    }
}