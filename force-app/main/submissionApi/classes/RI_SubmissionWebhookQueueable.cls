/**
 * @description Delivers a single webhook payload via HTTP POST. On failure (non-2xx or
 *              IO exception), chains itself with the next attempt using the exponential
 *              backoff defined in RI_SubmissionWebhookService. Appends every attempt
 *              to Quote_Request__c.Callback_Deliveries_JSON__c.
 */
@SuppressWarnings('PMD.CognitiveComplexity')
public without sharing class RI_SubmissionWebhookQueueable implements Queueable, Database.AllowsCallouts {
    private final Id envelopeId;
    private final String deliveryId;
    private final String eventName;
    private final String body;
    private final Integer attempt;

    @TestVisible
    private static HttpCalloutMock testMock;

    public RI_SubmissionWebhookQueueable(
        Id envelopeId,
        String deliveryId,
        String eventName,
        String body,
        Integer attempt
    ) {
        this.envelopeId = envelopeId;
        this.deliveryId = deliveryId;
        this.eventName = eventName;
        this.body = body;
        this.attempt = attempt;
    }

    public void execute(QueueableContext ctx) {
        Quote_Request__c envelope = loadEnvelope();
        if (envelope == null || String.isBlank(envelope.Callback_Url__c)) {
            return;
        }

        setStatus(envelope.Id, 'delivering');

        HttpRequest req = buildRequest(envelope);
        Integer status;
        String responseSnippet;
        Boolean success = false;
        try {
            Http http = new Http();
            HttpResponse res = testMock == null ? http.send(req) : testMock.respond(req);
            status = res.getStatusCode();
            responseSnippet = truncate(res.getBody(), 1024);
            success = (status != null && status >= 200 && status < 300);
        } catch (Exception e) {
            status = -1;
            responseSnippet = 'Exception: ' + truncate(e.getMessage(), 900);
        }

        appendDelivery(envelope.Id, status, responseSnippet, success);

        if (success) {
            setStatus(envelope.Id, 'delivered');
            return;
        }

        if (attempt < RI_SubmissionWebhookService.MAX_ATTEMPTS) {
            // Reuse same body/deliveryId so receiver can dedupe.
            RI_SubmissionWebhookQueueable retry = new RI_SubmissionWebhookQueueable(
                envelopeId,
                deliveryId,
                eventName,
                body,
                attempt + 1
            );
            Integer delay = RI_SubmissionWebhookService.delayMinutesForAttempt(attempt + 1);
            if (delay > 0) {
                System.enqueueJob(retry, delay);
            } else {
                System.enqueueJob(retry);
            }
            setStatus(envelope.Id, 'delivering');
        } else {
            setStatus(envelope.Id, 'failed');
            Logger.warn(
                'Webhook delivery exhausted retries for submission ' + envelope.Submission_Id__c + ' event ' + eventName
            );
            Logger.saveLog();
        }
    }

    private Quote_Request__c loadEnvelope() {
        List<Quote_Request__c> rows = [
            SELECT
                Id,
                Submission_Id__c,
                Callback_Url__c,
                Callback_Headers_JSON__c,
                Callback_Secret__c,
                Callback_Deliveries_JSON__c
            FROM Quote_Request__c
            WHERE Id = :envelopeId
            LIMIT 1
        ];
        return rows.isEmpty() ? null : rows[0];
    }

    private HttpRequest buildRequest(Quote_Request__c envelope) {
        HttpRequest req = new HttpRequest();
        req.setEndpoint(envelope.Callback_Url__c);
        req.setMethod('POST');
        req.setHeader('Content-Type', 'application/json');
        req.setHeader(RI_SubmissionWebhookService.HEADER_EVENT, eventName);
        req.setHeader(RI_SubmissionWebhookService.HEADER_DELIVERY_ID, deliveryId);
        applyCustomHeaders(req, envelope.Callback_Headers_JSON__c);
        String sig = RI_SubmissionWebhookService.sign(body, envelope.Callback_Secret__c);
        if (String.isNotBlank(sig)) {
            req.setHeader(RI_SubmissionWebhookService.HEADER_SIGNATURE, sig);
        }
        req.setBody(body);
        req.setTimeout(30000);
        return req;
    }

    private void applyCustomHeaders(HttpRequest req, String headersJson) {
        if (String.isBlank(headersJson)) {
            return;
        }
        try {
            Map<String, Object> parsed = (Map<String, Object>) JSON.deserializeUntyped(headersJson);
            for (String key : parsed.keySet()) {
                Object val = parsed.get(key);
                if (val != null) {
                    req.setHeader(key, String.valueOf(val));
                }
            }
        } catch (Exception e) {
            Logger.warn('Invalid Callback_Headers_JSON__c; skipping custom headers: ' + e.getMessage());
        }
    }

    private void appendDelivery(Id envId, Integer status, String responseSnippet, Boolean success) {
        List<Quote_Request__c> rows = [
            SELECT Id, Callback_Deliveries_JSON__c
            FROM Quote_Request__c
            WHERE Id = :envId
            FOR UPDATE
        ];
        if (rows.isEmpty()) {
            return;
        }
        Quote_Request__c env = rows[0];
        List<Object> history = new List<Object>();
        if (String.isNotBlank(env.Callback_Deliveries_JSON__c)) {
            try {
                history = (List<Object>) JSON.deserializeUntyped(env.Callback_Deliveries_JSON__c);
            } catch (Exception ignored) {
                history = new List<Object>();
            }
        }
        Map<String, Object> entry = new Map<String, Object>();
        entry.put('deliveryId', deliveryId);
        entry.put('event', eventName);
        entry.put('attempt', attempt);
        entry.put('deliveredAt', Datetime.now().formatGmt('yyyy-MM-dd\'T\'HH:mm:ss.SSS\'Z\''));
        entry.put('status', status);
        entry.put('success', success);
        entry.put('response', responseSnippet);
        history.add(entry);
        env.Callback_Deliveries_JSON__c = JSON.serialize(history);
        Database.update(env, false);
    }

    private void setStatus(Id envId, String status) {
        Quote_Request__c env = new Quote_Request__c(Id = envId, Callback_Status__c = status);
        Database.update(env, false);
    }

    private static String truncate(String val, Integer maxLen) {
        if (val == null) {
            return null;
        }
        return val.length() > maxLen ? val.substring(0, maxLen) : val;
    }
}
