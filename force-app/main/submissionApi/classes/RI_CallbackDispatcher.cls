/**
 * @description Queueable that delivers a single RI_Callback__c row to its
 *              receiver. Driven by RI_CallbackEventHandler implementations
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
     *              `abandoned`. Single org-wide cap. If a partner ever needs
     *              a different value, surface it via a CMT lookup keyed off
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
    private final Boolean resetAttempts;

    public RI_CallbackDispatcher(Id callbackId) {
        this(callbackId, false);
    }

    /**
     * @description Overload for the support-driven retry path. When
     *              `resetAttempts` is true, the dispatcher behaves as if
     *              this is attempt 1 regardless of the row's stored
     *              Attempt_Number__c. Lets the retry endpoint give an
     *              `abandoned` row a fresh retry budget without doing a
     *              pre-callout DML (which would trip "You have uncommitted
     *              work pending. Please commit or rollback before calling
     *              out"). The final DML at the end of execute writes the
     *              actual post-dispatch state, so the row's Status,
     *              Attempt_Number, Next_Retry_At etc. all reflect the
     *              fresh attempt outcome.
     */
    public RI_CallbackDispatcher(Id callbackId, Boolean resetAttempts) {
        this.callbackId = callbackId;
        this.resetAttempts = resetAttempts == true;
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

        Integer attempted = resetAttempts
            ? 1
            : (row.Attempt_Number__c == null ? 1 : Integer.valueOf(row.Attempt_Number__c));
        String body = handler.buildPayload(row, attempted);
        if (body == null) {
            // Parent vanished between schedule and dispatch — nothing
            // useful to send. Abandon rather than retry forever.
            markAbandoned(row, 'Handler returned null payload (parent record likely missing)');
            invokeAbandonHook(handler, row);
            return;
        }

        // Auth strategy: look up the parent's Source__c, ask
        // RI_Auth0TokenService for a token. The serviceKey is the source
        // value verbatim (matches Service_API_Setting__mdt.DeveloperName).
        // Token-yielding source → POST to URL__c with Bearer header.
        // No source / no Service_API_Setting row → POST to URL__c with no
        // auth header (acceptable per spec for unauthenticated receivers).
        //
        // Two-stage acquisition:
        //   (1) getToken — cache-first; the common path.
        //   (2) Pre-flight force-refresh — runs IFF stage 1 returned blank
        //       or threw. Avoids the wasted POST + receiver-side 401 round
        //       trip that a stale/empty cache would otherwise cost us.
        // The receiver-side 401 inline retry below still runs as a final
        // safety net when the receiver rejects a token that LOOKED valid
        // (token claims correct, but receiver decided otherwise mid-cache).
        //
        // Exceptions are logged via Logger.warn — silent swallow loses the
        // diagnostic signal (CMT missing? EC misconfigured? Auth0 5xx?)
        // that explains why a callback failed.
        String source = lookupParentSource(row.Name);
        String token = null;
        String tokenStageError = null;
        if (String.isNotBlank(source)) {
            try {
                token = RI_Auth0TokenService.getToken(source);
            } catch (Exception tokEx) {
                tokenStageError = 'getToken failed: ' + tokEx.getMessage();
                Logger.warn(
                    'RI_CallbackDispatcher token acquisition (source=' +
                        source +
                        ', callback=' +
                        row.Name +
                        '): ' +
                        tokenStageError
                );
            }
            if (String.isBlank(token)) {
                try {
                    token = RI_Auth0TokenService.getTokenForceRefresh(source);
                    tokenStageError = null;
                } catch (Exception refreshEx) {
                    tokenStageError =
                        (tokenStageError == null ? '' : tokenStageError + '; ') +
                        'force-refresh failed: ' +
                        refreshEx.getMessage();
                    Logger.warn(
                        'RI_CallbackDispatcher pre-flight force-refresh (source=' +
                            source +
                            ', callback=' +
                            row.Name +
                            '): ' +
                            refreshEx.getMessage()
                    );
                }
            }
        }

        // Apex forbids DML before callouts in the same transaction; the row
        // goes straight from pending/failed to a terminal state. The
        // Last_Attempted_At__c stamp captures the moment of the callout.
        HttpResponse resp = null;
        String ioError = null;
        try {
            resp = sendPost(row.URL__c, body, token);
        } catch (Exception e) {
            ioError = e.getMessage();
        }

        // 401 force-refresh: when the receiver rejects the cached token
        // (revoked / scope-changed / audience-mismatched mid-cache) — or
        // when the initial mint failed and we sent the request unauthenticated —
        // force-mint a fresh one and retry once inline. Matches the
        // ratingMaster pattern (RI_RMPrismCalloutHelper). The Apex retry
        // scheduler (1m → 5m → 30m → 2h → 12h) handles longer-horizon
        // failures, so this is bounded to a single inline retry.
        //
        // Notable: the guard intentionally does NOT require the initial
        // `token` to be non-blank, and does NOT require the refreshed token
        // to differ from the cached one. Both restrictions were present in
        // earlier revisions; both prevented recovery in valid scenarios
        // (initial mint failed → token was null → guard skipped refresh;
        // mock fixtures returning the same token twice → !fresh.equals skipped
        // retry). The retry is bounded to one attempt anyway, so the cost of
        // running it more aggressively is negligible.
        if (resp != null && resp.getStatusCode() == 401 && String.isNotBlank(source)) {
            String fresh = null;
            try {
                fresh = RI_Auth0TokenService.getTokenForceRefresh(source);
            } catch (Exception refreshEx) {
                fresh = null;
            }
            if (String.isNotBlank(fresh)) {
                try {
                    resp = sendPost(row.URL__c, body, fresh);
                    ioError = null;
                } catch (Exception e) {
                    ioError = e.getMessage();
                }
            }
        }

        row.Last_Attempted_At__c = Datetime.now();
        row.Request_Payload__c = body;

        if (ioError != null) {
            row.Error_Message__c = truncate(
                tokenStageError == null ? ioError : ('Token: ' + tokenStageError + ' | IO: ' + ioError),
                MAX_ERROR_MESSAGE
            );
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
            // When the auth chain failed on our side (mint + force-refresh both
            // returned null), the receiver almost always responds 401 with a
            // generic "missing token" message. Prefix the token-stage error so
            // post-mortem inspection of Error_Message__c shows the real cause
            // (e.g., "CMT missing", "Auth0 5xx", "EC misconfigured") instead
            // of the receiver's pass-through complaint.
            String httpMsg = 'HTTP ' + code + ': ' + resp.getStatus();
            row.Error_Message__c = truncate(
                tokenStageError == null ? httpMsg : ('Token: ' + tokenStageError + ' | ' + httpMsg),
                MAX_ERROR_MESSAGE
            );
            applyFailureOrAbandon(row, attempted);
            update row;
            if (row.Status__c == 'abandoned') {
                invokeAbandonHook(handler, row);
            }
        }
    }

    /**
     * @description Build + send the outbound POST. Extracted so the 401
     *              force-refresh retry can reuse the exact same request
     *              shape (only the Authorization header differs).
     */
    private static HttpResponse sendPost(String url, String body, String bearerToken) {
        HttpRequest req = new HttpRequest();
        req.setMethod('POST');
        req.setEndpoint(url);
        req.setHeader('Content-Type', 'application/json');
        req.setHeader('User-Agent', 'Renegade-Callback/1');
        if (String.isNotBlank(bearerToken)) {
            req.setHeader('Authorization', 'Bearer ' + bearerToken);
        }
        req.setTimeout(TIMEOUT_MS);
        req.setBody(body);
        return new Http().send(req);
    }

    /**
     * @description Reverse-lookup the parent Submission's Source__c via the
     *              callback Name. Returns null when no parent matches — the
     *              dispatcher then POSTs without an auth header.
     */
    @TestVisible
    private static String lookupParentSource(String callbackName) {
        if (String.isBlank(callbackName)) {
            return null;
        }
        List<Submission__c> rows = [
            SELECT Source__c
            FROM Submission__c
            WHERE Callback_Name__c = :callbackName
            LIMIT 1
        ];
        return rows.isEmpty() ? null : rows[0].Source__c;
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
