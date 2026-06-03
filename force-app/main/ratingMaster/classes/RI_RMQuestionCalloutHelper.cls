/**
 * Cloned from RI_QuestionCalloutServiceHelper for ratingMaster independence.
 * HTTP callout helper for Phoenix question endpoints.
 *
 * Auth: attaches Bearer token from RI_Auth0TokenService. On a 401, forces a
 * single token refresh and retries once. On a 5xx or socket-level CalloutException,
 * retries up to MAX_RETRY_ATTEMPTS more times, gated by remaining callout budget —
 * Phoenix's downstream VIN decode through EZLynx returns intermittent connection
 * resets that surface as 500s here.
 */
public class RI_RMQuestionCalloutHelper {
    static Renegade_Org_Settings__c settings = Renegade_Org_Settings__c.getOrgDefaults();
    static final String QUESTION_PATH = '/phoenix/api/v2/line-of-business/{0}/questions';
    static final String QUESTIONS_BY_CATEGORY = '/phoenix/api/v2/line-of-business/{0}/categories/{1}/questions?include_answered_questions=true';
    static final String VALIDATE_API = '/phoenix/api/v1/{0}/validations';

    static final String SERVICE_KEY = 'Phoenix';
    static final Integer HTTP_UNAUTHORIZED = 401;
    static final Integer HTTP_TIMEOUT_MS = 120000;
    static final Integer MAX_RETRY_ATTEMPTS = 2;
    static final Integer MIN_RETRY_STATUS = 500;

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
        Boolean tokenRefreshed = false;
        HttpResponse res = null;
        Exception lastEx = null;

        Integer totalAttempts = MAX_RETRY_ATTEMPTS + 1;
        for (Integer attempt = 0; attempt <= MAX_RETRY_ATTEMPTS; attempt++) {
            String attemptTag = '[attempt ' + (attempt + 1) + '/' + totalAttempts + ']';
            Boolean canRetry = attempt < MAX_RETRY_ATTEMPTS && hasCalloutBudget();
            String retryNote = canRetry ? ' — RETRYING' : ' — exhausted';

            try {
                res = sendOnce(endpoint, body, token);
                lastEx = null;
            } catch (CalloutException ce) {
                res = null;
                lastEx = ce;
                Logger.warn(
                    'Phoenix questions ' + attemptTag +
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
                Logger.warn('Phoenix questions ' + attemptTag + ' returned 401 — refreshing token and retrying (free)');
                try {
                    token = RI_Auth0TokenService.getTokenForceRefresh(SERVICE_KEY);
                    res = sendOnce(endpoint, body, token);
                    lastEx = null;
                    status = res.getStatusCode();
                } catch (CalloutException ce) {
                    res = null;
                    lastEx = ce;
                    Logger.warn(
                        'Phoenix questions ' + attemptTag +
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
                    Logger.warn('Phoenix questions ' + attemptTag + ' SUCCEEDED after ' + attempt + ' retry(ies)');
                }
                return res.getBody();
            }

            // 4xx → client error, do not retry.
            if (status < MIN_RETRY_STATUS) {
                Logger.warn(
                    'Phoenix questions ' + attemptTag +
                    ' returned ' + status + ' (4xx client error) — NOT RETRYING' +
                    ' endpoint=' + endpoint
                );
                Logger.saveLog();
                throw new CalloutException(
                    'Phoenix question API error: ' + status + ' - ' + res.getBody()
                );
            }

            // 5xx → log and fall through to retry decision.
            Logger.warn(
                'Phoenix questions ' + attemptTag +
                ' returned ' + status + ' (5xx server error)' +
                retryNote +
                ' endpoint=' + endpoint
            );
            if (!canRetry) {
                break;
            }
        }

        Logger.error(
            'Phoenix questions EXHAUSTED all ' + totalAttempts + ' attempts. endpoint=' +
            endpoint +
            ' lastStatus=' + (res == null ? 'n/a' : String.valueOf(res.getStatusCode())) +
            (lastEx == null ? '' : ' lastEx=' + lastEx.getMessage())
        );
        Logger.saveLog();

        if (res == null) {
            throw new CalloutException(
                'Phoenix question API unreachable after ' +
                (MAX_RETRY_ATTEMPTS + 1) +
                ' attempts: ' +
                (lastEx == null ? 'unknown error' : lastEx.getMessage())
            );
        }
        throw new CalloutException(
            'Phoenix question API error: ' + res.getStatusCode() + ' - ' + res.getBody()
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