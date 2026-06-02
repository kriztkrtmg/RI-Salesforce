/**
 * @description Handler for the SUBMISSION.CREATE callback event. Resolves the
 *              parent Submission via Submission__c.Callback_Name__c =
 *              callback.Name (parent owns the reference in the new model — see
 *              docs/openapi/cap-callback-refactor-plan.md) and builds the same
 *              JSON payload the legacy RI_CapWebhookPayloadBuilder produced,
 *              so receivers see no wire-shape diff when Phase 2 flips the
 *              feature flag.
 *
 *              Payload shape (mirrors the existing one verbatim):
 *              {
 *                "event":           "submission.<status>",
 *                "submissionId":    "a0X...",
 *                "accountId":       "001...",
 *                "legacyAccountId": "acc-123",
 *                "status":          "completed",
 *                "source":          "agency_height",
 *                "channel":         "API",
 *                "agentCode":       "AGT-001",
 *                "submittedAt":     "...",
 *                "policyOutcomes":  [...],
 *                "attemptNumber":   1,
 *                "timestamp":       1716800000000
 *              }
 *
 *              A later phase can switch `event` to the explicit
 *              Event_Type__c value ("SUBMISSION.CREATE") once receivers are
 *              notified — kept legacy-shaped here intentionally.
 *
 *              Instantiated via Type.newInstance() — needs a public no-arg
 *              constructor (the implicit default suffices).
 */
public with sharing class RI_SubmissionCreateCallbackHandler extends RI_CallbackEventHandlerBase {
    public override String buildPayload(RI_Callback__c callback, Integer attemptNumber) {
        if (callback == null || String.isBlank(callback.Name)) {
            return null;
        }
        Submission__c env = lookupParent(callback.Name);
        if (env == null) {
            // Parent vanished between schedule and dispatch — nothing meaningful
            // to send. Return null so the dispatcher can abandon explicitly.
            return null;
        }
        Integer attempt = attemptNumber == null ? 1 : attemptNumber;

        Map<String, Object> body = new Map<String, Object>();
        body.put('event', deriveEvent(env.Status__c));
        body.put('submissionId', env.Id);
        body.put('accountId', env.Account__c);
        if (env.Account__r != null) {
            body.put('legacyAccountId', env.Account__r.Legacy_AccountId__c);
        }
        body.put('status', env.Status__c);
        body.put('source', env.Source__c);
        body.put('channel', env.Channel__c);
        body.put('agentCode', env.Agent_Code__c);
        body.put('submittedAt', env.Submitted_At__c);
        body.put('policyOutcomes', parseJsonSafe(env.Policy_Outcomes_JSON__c));
        body.put('attemptNumber', attempt);
        body.put('timestamp', Datetime.now().getTime());
        return JSON.serialize(body, true);
    }

    public override String resolveNamedCredential(RI_Callback__c callback) {
        if (callback == null || String.isBlank(callback.Name)) {
            return null;
        }
        Submission__c env = lookupParent(callback.Name);
        if (env == null || String.isBlank(env.Source__c)) {
            return null;
        }
        return RI_CallbackRouter.resolveByPartnerSource(env.Source__c);
    }

    // onDelivered / onAbandoned: inherit no-op defaults from
    // RI_CallbackEventHandlerBase. No parent state to flip today; if a
    // "last_callback_delivered_at" field ever lands on Submission__c, set
    // it here.

    private static Submission__c lookupParent(String callbackName) {
        List<Submission__c> rows = [
            SELECT
                Id,
                Account__c,
                Account__r.Legacy_AccountId__c,
                Status__c,
                Source__c,
                Channel__c,
                Agent_Code__c,
                Submitted_At__c,
                Policy_Outcomes_JSON__c
            FROM Submission__c
            WHERE Callback_Name__c = :callbackName
            LIMIT 1
        ];
        return rows.isEmpty() ? null : rows[0];
    }

    private static String deriveEvent(String status) {
        if (String.isBlank(status)) {
            return 'submission.unknown';
        }
        return 'submission.' + status.toLowerCase();
    }

    private static Object parseJsonSafe(String raw) {
        if (String.isBlank(raw)) {
            return null;
        }
        try {
            return JSON.deserializeUntyped(raw);
        } catch (Exception ignored) {
            return null;
        }
    }
}
