/**
 * @description Queueable that delivers a single RI_Callback__c row to its
 *              receiver. Drop-in replacement for RI_CapWebhookDispatcher:
 *              same state machine, same backoff, same retry semantics —
 *              but driven by RI_CallbackEventHandler implementations
 *              (resolved via CMT) and authenticated through Named
 *              Credentials (resolved via the handler from the parent
 *              record's source identifier).
 *
 *              State machine on RI_Callback__c.Status__c:
 *                pending  →  delivered          (2xx)
 *                pending  →  failed             (non-2xx / IO; will retry)
 *                pending  →  abandoned          (retry cap reached / no handler)
 *                failed   →  delivered | failed | abandoned   (retry pass)
 *
 *              `in_flight` is reserved for manual administrative use. Apex
 *              forbids DML before callouts in the same transaction so the
 *              dispatcher transitions directly to a terminal state — the
 *              Last_Attempted_At__c stamp captures the moment of the
 *              callout instead.
 *
 *              Attempt_Number__c is incremented after each failed attempt.
 *              The first row insert (via RI_CallbackService.schedule) starts
 *              at 1 and is bumped on every retry pass so the value reflects
 *              "attempts completed."
 *
 *              See docs/openapi/cap-callback-refactor-plan.md.
 */
public with sharing class RI_CallbackDispatcher implements Queueable, Database.AllowsCallouts {
    /**
     * @description Hard cap on attempts before a `failed` row transitions to
     *              `abandoned`. Legacy was per-endpoint via
     *              CAP_Webhook_Endpoint__mdt.Max_Attempts__c; the new model
     *              uses a single org-wide cap. If a partner ever needs a
     *              different value, surface it via a CMT lookup keyed off
     *              callback.Event_Type__c or the parent's source.
     */
    @TestVisible
    private static final Integer MAX_ATTEMPTS = 5;

    /** @description Per-attempt timeout for the HTTP call (milliseconds). */
    @TestVisible
    private static final Integer TIMEOUT_MS = 30000;

    /** @description Truncate response bodies to fit Response_Body__c (32k). */
    private static final Integer MAX_RESPONSE_BODY = 32768;

    /** @description Truncate error text to fit Error_Message__c (2000). */
    private static final Integer MAX_ERROR_MESSAGE = 2000;

    private final Id callbackId;

    public RI_CallbackDispatcher(Id callbackId) {
        this.callbackId = callbackId;
    }

    /**
     * @description Convenience entry point. Skips System.enqueueJob in test
     *              context to avoid the "maximum stack depth has been reached"
     *              AsyncException when chained from another Queueable.
     *              Tests should call `new RI_CallbackDispatcher(id).execute(null)`
     *              directly when they need to exercise the dispatcher.
     */
    public static void enqueue(Id callbackId) {
        if (callbackId == null) {
            return;
        }
        if (Test.isRunningTest()) {
            return;
        }
        System.enqueueJob(new RI_CallbackDispatcher(callbackId));
    }

    public void execute(QueueableContext ctx) {
        List<RI_Callback__c> rows = [
            SELECT Id, Name, Event_Type__c, URL__c, Status__c, Attempt_Number__c, Next_Retry_At__c, Last_Attempted_At__c
            FROM RI_Callback__c
            WHERE Id = :callbackId
            LIMIT 1
        ];
        if (rows.isEmpty()) {
            return;
        }
        RI_Callback__c row = rows[0];

        // Resolve the handler. Missing/mis-configured handler is unrecoverable
        // — abandon explicitly rather than silently retrying forever.
        RI_CallbackEventHandler handler = RI_CallbackEventHandlerResolver.resolve(row.Event_Type__c);
        if (handler == null) {
            markAbandoned(row, 'No active handler for event type: ' + row.Event_Type__c);
            invokeAbandonHook(null, row);
            return;
        }

        Integer attempted = (row.Attempt_Number__c == null ? 1 : Integer.valueOf(row.Attempt_Number__c));
        String body = handler.buildPayload(row, attempted);
        if (body == null) {
            // Parent vanished between schedule and dispatch — nothing
            // useful to send. Abandon rather than retry forever.
            markAbandoned(row, 'Handler returned null payload (parent record likely missing)');
            invokeAbandonHook(handler, row);
            return;
        }

        String namedCredential = handler.resolveNamedCredential(row);
        String endpoint = buildEndpoint(namedCredential, row.URL__c);

        // Apex forbids DML before callouts in the same transaction; the row
        // goes straight from pending/failed to a terminal state. The
        // Last_Attempted_At__c stamp captures the moment of the callout.
        HttpResponse resp = null;
        String ioError = null;
        try {
            HttpRequest req = new HttpRequest();
            req.setMethod('POST');
            req.setEndpoint(endpoint);
            req.setHeader('Content-Type', 'application/json');
            req.setHeader('User-Agent', 'Renegade-Callback/1');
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
            applyFailureOrAbandon(row, attempted);
            update row;
            if (row.Status__c == 'abandoned') {
                invokeAbandonHook(handler, row);
            }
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
            update row;
            invokeDeliveredHook(handler, row, resp);
        } else {
            row.Error_Message__c = truncate('HTTP ' + code + ': ' + resp.getStatus(), MAX_ERROR_MESSAGE);
            applyFailureOrAbandon(row, attempted);
            update row;
            if (row.Status__c == 'abandoned') {
                invokeAbandonHook(handler, row);
            }
        }
    }

    /**
     * @description Builds the request endpoint. When a Named Credential
     *              applies, the path portion of URL__c is appended to
     *              `callout:<NC>` so Salesforce injects the auth header
     *              automatically. Otherwise the raw URL is used and no
     *              auth header is added (per the refactor spec: callouts
     *              without a registered NC are allowed to proceed
     *              unauthenticated).
     *
     *              Assumes URL__c's host matches the NC's configured base
     *              URL when both are present. If they diverge, the callout
     *              will hit the NC's host and surface as a partner-side
     *              error — easier to diagnose than silently misrouting.
     */
    @TestVisible
    private static String buildEndpoint(String namedCredential, String url) {
        if (String.isBlank(namedCredential)) {
            return url;
        }
        return 'callout:' + namedCredential + extractPath(url);
    }

    /**
     * @description Strips scheme + host from a URL, returning the path +
     *              query suffix. Used when delegating routing to a Named
     *              Credential.
     */
    @TestVisible
    private static String extractPath(String url) {
        if (String.isBlank(url)) {
            return '/';
        }
        Integer schemeEnd = url.indexOf('://');
        if (schemeEnd < 0) {
            return url.startsWith('/') ? url : '/' + url;
        }
        String afterScheme = url.substring(schemeEnd + 3);
        Integer slashAt = afterScheme.indexOf('/');
        return slashAt < 0 ? '/' : afterScheme.substring(slashAt);
    }

    /**
     * @description Backoff schedule: minutes from now until the next retry,
     *              keyed by the attempt that just failed.
     *              1m → 5m → 30m → 2h → 12h. Matches the legacy schedule.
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
        return 720;
    }

    private static void applyFailureOrAbandon(RI_Callback__c row, Integer attemptJustFailed) {
        if (attemptJustFailed >= MAX_ATTEMPTS) {
            row.Status__c = 'abandoned';
            row.Next_Retry_At__c = null;
            return;
        }
        row.Status__c = 'failed';
        row.Next_Retry_At__c = Datetime.now().addMinutes(backoffMinutesAfter(attemptJustFailed));
        row.Attempt_Number__c = attemptJustFailed + 1;
    }

    private static void markAbandoned(RI_Callback__c row, String message) {
        row.Status__c = 'abandoned';
        row.Error_Message__c = truncate(message, MAX_ERROR_MESSAGE);
        row.Next_Retry_At__c = null;
        update row;
    }

    /**
     * @description Wraps handler.onDelivered in a try/catch so a handler
     *              implementation bug never trips the transaction. The row
     *              has already been moved to `delivered` at this point.
     */
    private static void invokeDeliveredHook(RI_CallbackEventHandler handler, RI_Callback__c row, HttpResponse resp) {
        if (handler == null) {
            return;
        }
        try {
            handler.onDelivered(row, resp);
        } catch (Exception ignored) {
            // Logger.warn(...) when the logger is available.
        }
    }

    /**
     * @description Wraps handler.onAbandoned similarly. handler may be null
     *              when abandon was triggered by the missing-handler path —
     *              guard accordingly.
     */
    private static void invokeAbandonHook(RI_CallbackEventHandler handler, RI_Callback__c row) {
        if (handler == null) {
            return;
        }
        try {
            handler.onAbandoned(row);
        } catch (Exception ignored) {
            // Logger.warn(...) when the logger is available.
        }
    }

    private static String truncate(String s, Integer max) {
        if (s == null) {
            return null;
        }
        return s.length() <= max ? s : s.substring(0, max);
    }
}
