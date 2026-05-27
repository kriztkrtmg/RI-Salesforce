/**
 * @description Queueable that delivers a single Submission_Callback__c row to
 *              its receiver. Runs the POST, captures the response, and on
 *              failure schedules a retry by setting Next_Retry_At__c. A
 *              schedulable scanner (RI_CapWebhookRetryScheduler) picks up
 *              `failed` rows whose retry time has arrived and enqueues a
 *              fresh dispatcher for the same row.
 *
 *              State machine on Submission_Callback__c.Status__c:
 *                pending  →  delivered          (2xx)
 *                pending  →  failed             (non-2xx / IO; will retry)
 *                pending  →  abandoned          (retry cap reached)
 *                failed   →  delivered | failed | abandoned   (retry pass)
 *
 *              The `in_flight` value is reserved for manual administrative use;
 *              the dispatcher itself transitions directly from pending/failed
 *              to a terminal state because Salesforce forbids DML before
 *              callouts in the same transaction.
 *
 *              Attempt_Number__c is incremented after each attempt. The first
 *              insertion (via schedulePending) starts at 1 and is bumped on
 *              every retry pass so the row's value reflects "attempts completed."
 */
public with sharing class RI_CapWebhookDispatcher implements Queueable, Database.AllowsCallouts {
    /** @description Default cap when an endpoint doesn't override it. */
    @TestVisible
    private static final Integer DEFAULT_MAX_ATTEMPTS = 5;

    /** @description Per-attempt timeout for the HTTP call (milliseconds). */
    @TestVisible
    private static final Integer TIMEOUT_MS = 30000;

    /** @description Truncate response bodies to fit Response_Body__c (32k). */
    private static final Integer MAX_RESPONSE_BODY = 32768;

    /** @description Truncate error text to fit Error_Message__c (2000). */
    private static final Integer MAX_ERROR_MESSAGE = 2000;

    private final Id callbackId;

    public RI_CapWebhookDispatcher(Id callbackId) {
        this.callbackId = callbackId;
    }

    /**
     * @description Convenience: enqueue dispatchers for every `pending` row on
     *              a submission. Called by RI_CapCallbackService.enqueueForSubmission
     *              from finalizeEnvelope() when status transitions away from
     *              processing.
     */
    public static void enqueue(Id callbackId) {
        if (callbackId == null) {
            return;
        }
        if (Test.isRunningTest() && !canEnqueueInTest()) {
            // In tests the framework allows only one chained Queueable per
            // transaction; skip the chain so unit tests stay deterministic.
            return;
        }
        System.enqueueJob(new RI_CapWebhookDispatcher(callbackId));
    }

    public void execute(QueueableContext ctx) {
        List<Submission_Callback__c> rows = [
            SELECT Id, Submission__c, URL__c, Status__c, Attempt_Number__c, Next_Retry_At__c, Last_Attempted_At__c
            FROM Submission_Callback__c
            WHERE Id = :callbackId
            LIMIT 1
        ];
        if (rows.isEmpty()) {
            return;
        }
        Submission_Callback__c row = rows[0];

        // Pre-flight: confirm the URL is still on the allowlist (an admin
        // may have deactivated the endpoint after the row was scheduled).
        CAP_Webhook_Endpoint__mdt endpoint = RI_CapWebhookAllowlist.resolve(row.URL__c);
        if (endpoint == null) {
            markAbandoned(row, 'URL host is not on the active CAP_Webhook_Endpoint__mdt allowlist');
            return;
        }

        Integer maxAttempts = endpoint.Max_Attempts__c == null
            ? DEFAULT_MAX_ATTEMPTS
            : Integer.valueOf(endpoint.Max_Attempts__c);

        Integer attempted = (row.Attempt_Number__c == null ? 1 : Integer.valueOf(row.Attempt_Number__c));
        String body = RI_CapWebhookPayloadBuilder.build(row.Submission__c, attempted);
        if (body == null) {
            // Submission disappeared between schedule and dispatch — nothing
            // useful to send. Mark abandoned rather than retrying forever.
            markAbandoned(row, 'Submission record not found at dispatch time');
            return;
        }

        // Salesforce forbids DML before callouts in the same transaction, so
        // we don't write the `in_flight` waypoint — we just record the final
        // result. The Last_Attempted_At__c stamp captures the moment instead.
        HttpResponse resp = null;
        String ioError = null;
        try {
            HttpRequest req = new HttpRequest();
            req.setMethod('POST');
            req.setEndpoint(row.URL__c);
            req.setHeader('Content-Type', 'application/json');
            req.setHeader('User-Agent', 'Renegade-CAP-Webhook/1');
            String sig = RI_CapWebhookSignature.header(endpoint.Signing_Secret__c, body);
            if (sig != null) {
                req.setHeader('X-CAP-Signature', sig);
            }
            req.setTimeout(TIMEOUT_MS);
            req.setBody(body);
            resp = new Http().send(req);
        } catch (Exception e) {
            ioError = e.getMessage();
        }

        row.Last_Attempted_At__c = Datetime.now();
        row.Request_Payload__c = body;

        if (ioError != null) {
            row.Error_Message__c = truncate(ioError, MAX_ERROR_MESSAGE);
            row.HTTP_Status_Code__c = null;
            row.Response_Body__c = null;
            applyFailureOrAbandon(row, attempted, maxAttempts);
            update row;
            return;
        }

        Integer code = resp.getStatusCode();
        row.HTTP_Status_Code__c = code;
        row.Response_Body__c = truncate(resp.getBody(), MAX_RESPONSE_BODY);

        if (code >= 200 && code < 300) {
            row.Status__c = 'delivered';
            row.Delivered_At__c = Datetime.now();
            row.Error_Message__c = null;
            row.Next_Retry_At__c = null;
        } else {
            row.Error_Message__c = truncate('HTTP ' + code + ': ' + resp.getStatus(), MAX_ERROR_MESSAGE);
            applyFailureOrAbandon(row, attempted, maxAttempts);
        }
        update row;
    }

    /**
     * @description Backoff schedule: minutes from now until the next retry,
     *              keyed by the attempt that just failed. Matches the doc:
     *              1m → 5m → 30m → 2h → 12h.
     */
    @TestVisible
    private static Integer backoffMinutesAfter(Integer attemptJustFailed) {
        if (attemptJustFailed <= 1) {
            return 1;
        }
        if (attemptJustFailed == 2) {
            return 5;
        }
        if (attemptJustFailed == 3) {
            return 30;
        }
        if (attemptJustFailed == 4) {
            return 120;
        }
        return 720; // 12h
    }

    private static void applyFailureOrAbandon(
        Submission_Callback__c row,
        Integer attemptJustFailed,
        Integer maxAttempts
    ) {
        if (attemptJustFailed >= maxAttempts) {
            row.Status__c = 'abandoned';
            row.Next_Retry_At__c = null;
            return;
        }
        row.Status__c = 'failed';
        row.Next_Retry_At__c = Datetime.now().addMinutes(backoffMinutesAfter(attemptJustFailed));
        // Bump attempt count so the next dispatch reflects the new count.
        row.Attempt_Number__c = attemptJustFailed + 1;
    }

    private static void markAbandoned(Submission_Callback__c row, String message) {
        row.Status__c = 'abandoned';
        row.Error_Message__c = truncate(message, MAX_ERROR_MESSAGE);
        row.Next_Retry_At__c = null;
        update row;
    }

    private static String truncate(String s, Integer max) {
        if (s == null) {
            return null;
        }
        return s.length() <= max ? s : s.substring(0, max);
    }

    /**
     * @description Apex test framework allows only one chained Queueable per
     *              transaction. When we're already inside a Queueable's
     *              test execution, skip enqueueing another. Outside of tests
     *              this is always true.
     */
    private static Boolean canEnqueueInTest() {
        try {
            return Limits.getLimitQueueableJobs() - Limits.getQueueableJobs() > 0;
        } catch (Exception ignored) {
            return false;
        }
    }
}
