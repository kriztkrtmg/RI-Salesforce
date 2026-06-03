/**
 * @description Handler for the SUBMISSION.UPDATE callback event. Emits when
 *              `PATCH /api/v2/cap/submissions/{id}` modifies a Submission and
 *              the caller registered a callback URL. The parent Submission is
 *              still present at dispatch time (PATCH doesn't delete), so the
 *              handler reads its current state and emits a notification with
 *              the post-update snapshot.
 *
 *              Payload shape:
 *              {
 *                "event":           "submission.updated",
 *                "eventType":       "SUBMISSION.UPDATE",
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
 *              `eventType` is the explicit dotted Event_Type__c value — useful
 *              for receivers that want unambiguous create-vs-update routing on
 *              the wire (the legacy status-derived `event` field doesn't
 *              distinguish them). New receivers are expected to read
 *              `eventType`; legacy `event` is included for parity with the
 *              CREATE shape.
 *
 *              Not yet exercised — kept until `PATCH /api/v2/cap/submissions/{id}`
 *              wires up callbacks. Schedule path will pass `SUBMISSION.UPDATE`
 *              to RI_CallbackService.schedule and this handler resolves
 *              automatically via the RI_Callback_Event_Handler__mdt row.
 *
 *              Instantiated via Type.newInstance() — needs a public no-arg
 *              constructor (the implicit default suffices).
 */
public with sharing class RI_SubmissionUpdateCallbackHandler extends RI_CallbackEventHandlerBase {
    public override String buildPayload(RI_Callback__c callback, Integer attemptNumber) {
        if (callback == null || String.isBlank(callback.Name)) {
            return null;
        }
        Submission__c env = lookupParent(callback.Name);
        if (env == null) {
            return null;
        }
        Integer attempt = attemptNumber == null ? 1 : attemptNumber;

        Map<String, Object> body = new Map<String, Object>();
        body.put('event', 'submission.updated');
        body.put('eventType', callback.Event_Type__c);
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
