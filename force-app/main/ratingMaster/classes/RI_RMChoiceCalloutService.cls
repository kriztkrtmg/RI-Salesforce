/**
 * Cloned from RI_ChoiceCalloutService + RI_ChoiceCalloutServiceHelper for ratingMaster independence.
 * Handles typeahead search and dependent/journey choice API calls.
 *
 * Auth: attaches Bearer token from RI_Auth0TokenService. On a 401, forces a
 * single token refresh and retries once. On a 5xx or socket-level
 * CalloutException, retries up to MAX_RETRY_ATTEMPTS more times — Phoenix's
 * VIN-driven choices go through EZLynx which sometimes returns connection resets.
 *
 * Non-2xx responses do NOT throw. The choices endpoint legitimately returns 400
 * when dependent question values are missing/invalid (e.g. a random VIN that
 * EZLynx can't decode); surfacing that as an AuraHandledException explodes the
 * LWC. Instead, log a warning and return null so callers degrade to empty
 * choice lists.
 */
public class RI_RMChoiceCalloutService {
    static Renegade_Org_Settings__c settings = Renegade_Org_Settings__c.getOrgDefaults();
    static final String CHOICES_URL = '/phoenix/api/v2/{0}/{1}/choices';

    static final String SERVICE_KEY = 'Phoenix';
    static final Integer HTTP_UNAUTHORIZED = 401;
    static final Integer HTTP_TIMEOUT_MS = 120000;
    static final Integer MAX_RETRY_ATTEMPTS = 2;
    static final Integer MIN_RETRY_STATUS = 500;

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
        Boolean tokenRefreshed = false;
        HttpResponse res = null;
        Exception lastEx = null;

        Integer totalAttempts = MAX_RETRY_ATTEMPTS + 1;
        for (Integer attempt = 0; attempt <= MAX_RETRY_ATTEMPTS; attempt++) {
            String attemptTag = '[attempt ' + (attempt + 1) + '/' + totalAttempts + ']';
            Boolean canRetry = attempt < MAX_RETRY_ATTEMPTS && hasCalloutBudget();
            String retryNote = canRetry ? ' — RETRYING' : ' — exhausted, will return empty';

            try {
                res = sendOnce(endpoint, requestPayload, token);
                lastEx = null;
            } catch (CalloutException ce) {
                res = null;
                lastEx = ce;
                Logger.warn(
                    'Phoenix choices ' + attemptTag +
                    ' FAILED (socket error): ' + ce.getMessage() +
                    retryNote +
                    ' endpoint=' + endpoint
                );
                if (canRetry) {
                    continue;
                }
                break;
            }

            Integer status = res.getStatusCode();

            // 401 on first attempt only → refresh token and retry once, no attempt cost.
            if (status == HTTP_UNAUTHORIZED && !tokenRefreshed) {
                tokenRefreshed = true;
                Logger.warn('Phoenix choices ' + attemptTag + ' returned 401 — refreshing token and retrying (free)');
                try {
                    token = RI_Auth0TokenService.getTokenForceRefresh(SERVICE_KEY);
                    res = sendOnce(endpoint, requestPayload, token);
                    lastEx = null;
                    status = res.getStatusCode();
                } catch (CalloutException ce) {
                    res = null;
                    lastEx = ce;
                    Logger.warn(
                        'Phoenix choices ' + attemptTag +
                        ' FAILED after token refresh (socket error): ' + ce.getMessage() +
                        retryNote
                    );
                    if (canRetry) {
                        continue;
                    }
                    break;
                }
            }

            if (status >= 200 && status < 300) {
                if (attempt > 0) {
                    Logger.warn('Phoenix choices ' + attemptTag + ' SUCCEEDED after ' + attempt + ' retry(ies)');
                }
                return res.getBody();
            }

            // 4xx from Phoenix on the choices endpoint = "no choices available for this
            // dependent state" (random/invalid VIN that EZLynx can't decode, missing
            // parent answer, stale dependents). Client error — retrying with the same
            // payload won't help, so don't retry and don't throw.
            if (status < MIN_RETRY_STATUS) {
                Logger.warn(
                    'Phoenix choices ' + attemptTag +
                    ' returned ' + status + ' (4xx client error) — NOT RETRYING, returning empty.' +
                    ' body=' + res.getBody() +
                    ' endpoint=' + endpoint
                );
                Logger.saveLog();
                return null;
            }

            // 5xx → log and fall through to retry decision.
            Logger.warn(
                'Phoenix choices ' + attemptTag +
                ' returned ' + status + ' (5xx server error)' +
                retryNote +
                ' endpoint=' + endpoint
            );
            if (!canRetry) {
                break;
            }
        }

        // Exhausted retries or final socket failure — surface to the LWC so it can
        // render an inline "couldn't load options, please retry" hint on the field.
        // 4xx returns null silently above (Phoenix legitimately said "no data for
        // this dependent state"); only true server/socket failures reach here.
        Logger.error(
            'Phoenix choices EXHAUSTED all ' + totalAttempts + ' attempts. endpoint=' +
            endpoint +
            ' lastStatus=' + (res == null ? 'n/a' : String.valueOf(res.getStatusCode())) +
            (lastEx == null ? '' : ' lastEx=' + lastEx.getMessage())
        );
        Logger.saveLog();
        if (res == null) {
            throw new CalloutException(
                'Phoenix choices unreachable after ' + totalAttempts + ' attempts: ' +
                (lastEx == null ? 'unknown error' : lastEx.getMessage())
            );
        }
        throw new CalloutException(
            'Phoenix choices API error: ' + res.getStatusCode() + ' - ' + res.getBody()
        );
    }

    private static Boolean hasCalloutBudget() {
        return Limits.getCallouts() < Limits.getLimitCallouts() - 2;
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