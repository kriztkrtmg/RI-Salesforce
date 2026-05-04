/**
 * Cloned from RI_ChoiceCalloutService + RI_ChoiceCalloutServiceHelper for ratingMaster independence.
 * Handles typeahead search and dependent/journey choice API calls.
 *
 * Auth: attaches Bearer token from RI_Auth0TokenService. On a 401 response,
 * forces a token refresh and retries the request once before surfacing the
 * failure.
 */
public class RI_RMChoiceCalloutService {
    static Renegade_Org_Settings__c settings = Renegade_Org_Settings__c.getOrgDefaults();
    static final String CHOICES_URL = '/phoenix/api/v2/{0}/{1}/choices';

    static final String SERVICE_KEY = 'Phoenix';
    static final Integer HTTP_UNAUTHORIZED = 401;
    static final Integer HTTP_TIMEOUT_MS = 120000;

    /**
     * Gets choices for a dependent/journey question based on parent answers.
     */
    public static List<RI_RMChoiceWrapper> getChoicesForQuestion(
        Quote_Request__c quoteRequest,
        String questionToGetChoicesFor,
        List<RI_RMQuestionWrapper> answers
    ) {
        Map<String, Object> requestPayload = new Map<String, Object>();
        requestPayload.put('baseRequest', buildBaseRequestNode(quoteRequest));
        requestPayload.put('additionalParameters', buildAnswersNode(answers));
        String responseRaw = doPost(
            quoteRequest.Line_of_Business_Type__c,
            questionToGetChoicesFor,
            JSON.serialize(requestPayload)
        );
        List<RI_RMChoiceWrapper> returnChoices = new List<RI_RMChoiceWrapper>();
        if (String.isNotBlank(responseRaw)) {
            returnChoices = (List<RI_RMChoiceWrapper>) JSON.deserialize(responseRaw, List<RI_RMChoiceWrapper>.class);
        }
        return returnChoices;
    }

    /**
     * Gets typeahead choices based on user-typed text.
     */
    public static List<RI_RMChoiceWrapper> getChoicesForTypeahead(
        Quote_Request__c quoteRequest,
        String questionToGetChoicesFor,
        String valueTyped
    ) {
        Map<String, Object> requestPayload = new Map<String, Object>();
        requestPayload.put('baseRequest', buildBaseRequestNode(quoteRequest));
        requestPayload.put('query', valueTyped);
        String responseRaw = doPost(
            quoteRequest.Line_of_Business_Type__c,
            questionToGetChoicesFor,
            JSON.serialize(requestPayload)
        );
        List<RI_RMChoiceWrapper> returnChoices = new List<RI_RMChoiceWrapper>();
        if (String.isNotBlank(responseRaw)) {
            returnChoices = (List<RI_RMChoiceWrapper>) JSON.deserialize(responseRaw, List<RI_RMChoiceWrapper>.class);
        }
        return returnChoices;
    }

    /**
     * Gets typeahead choices by code (for prefill/resume).
     */
    public static List<RI_RMChoiceWrapper> getChoiceForTypeaheadCode(
        Quote_Request__c quoteRequest,
        String questionToGetChoicesFor,
        String code
    ) {
        Map<String, Object> requestPayload = new Map<String, Object>();
        requestPayload.put('baseRequest', buildBaseRequestNode(quoteRequest));
        requestPayload.put('code', code);
        String responseRaw = doPost(
            quoteRequest.Line_of_Business_Type__c,
            questionToGetChoicesFor,
            JSON.serialize(requestPayload)
        );
        List<RI_RMChoiceWrapper> returnChoices = new List<RI_RMChoiceWrapper>();
        if (String.isNotBlank(responseRaw)) {
            returnChoices = (List<RI_RMChoiceWrapper>) JSON.deserialize(responseRaw, List<RI_RMChoiceWrapper>.class);
        }
        return returnChoices;
    }

    // ── Private Helpers ──

    private static Map<String, Object> buildBaseRequestNode(Quote_Request__c quoteRequest) {
        Map<String, Object> baseRequest = new Map<String, Object>();
        baseRequest.put('carriers', RI_RMCalloutServicesUtil.buildCarrierNode(quoteRequest));
        baseRequest.put('address', RI_RMCalloutServicesUtil.buildAddressNode(quoteRequest));
        return baseRequest;
    }

    private static Map<String, Object> buildAnswersNode(List<RI_RMQuestionWrapper> answeredQuestions) {
        Map<String, Object> answersNode = new Map<String, Object>();
        for (RI_RMQuestionWrapper currentQuestion : answeredQuestions) {
            answersNode.put(currentQuestion.questionId, currentQuestion.answer);
        }
        return answersNode;
    }

    private static String doPost(String lobType, String questionId, String requestPayload) {
        String endpoint =
            settings.Renegade_Base_URL__c + String.format(CHOICES_URL, new List<Object>{ lobType, questionId });

        String token = RI_Auth0TokenService.getToken(SERVICE_KEY);
        HttpResponse res = sendOnce(endpoint, requestPayload, token);

        if (res.getStatusCode() == HTTP_UNAUTHORIZED) {
            String freshToken = RI_Auth0TokenService.getTokenForceRefresh(SERVICE_KEY);
            res = sendOnce(endpoint, requestPayload, freshToken);
        }

        if (res.getStatusCode() < 200 || res.getStatusCode() >= 300) {
            throw new CalloutException(
                'Phoenix choices API error: ' + res.getStatusCode() + ' - ' + res.getBody()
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