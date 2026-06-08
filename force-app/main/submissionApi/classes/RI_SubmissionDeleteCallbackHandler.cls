/**
 * @description Handler for the SUBMISSION.DELETE callback event. Emits when
 *              `DELETE /api/v2/cap/submissions/{id}` removes a Submission and
 *              the caller registered a callback URL.
 *
 *              Important semantic: the parent Submission may already be deleted
 *              by the time this handler runs (the delete-then-notify ordering
 *              is the only way a DELETE callback makes sense). The schedule
 *              path is therefore expected to capture identifying context on the
 *              callback row itself (Request_Payload__c pre-staged, or an
 *              extension field) BEFORE the parent delete. This handler falls
 *              back to a minimal payload built from the callback row alone
 *              when the parent lookup misses.
 *
 *              Payload shape (full — parent still present):
 *              {
 *                "event":           "submission.deleted",
 *                "eventType":       "SUBMISSION.DELETE",
 *                "submissionId":    "a0X...",
 *                "accountId":       "001...",
 *                "legacyAccountId": "acc-123",
 *                "attemptNumber":   1,
 *                "timestamp":       1716800000000
 *              }
 *
 *              Payload shape (minimal — parent already gone):
 *              {
 *                "event":           "submission.deleted",
 *                "eventType":       "SUBMISSION.DELETE",
 *                "callbackName":    "CBK-00012345",
 *                "attemptNumber":   1,
 *                "timestamp":       1716800000000
 *              }
 *
 *              Not yet exercised — kept until `DELETE /api/v2/cap/submissions/{id}`
 *              wires up callbacks. At that point, the schedule path will need
 *              to pre-stage the submissionId / accountId on the callback row
 *              (e.g., as JSON in Request_Payload__c) before the parent delete
 *              so the minimal-payload branch isn't TOO minimal for receivers.
 *
 *              Instantiated via Type.newInstance() — needs a public no-arg
 *              constructor (the implicit default suffices).
 */
public with sharing class RI_SubmissionDeleteCallbackHandler extends RI_CallbackEventHandlerBase {
    public override String buildPayload(RI_Callback__c callback, Integer attemptNumber) {
        if (callback == null || String.isBlank(callback.Name)) {
            return null;
        }
        Integer attempt = attemptNumber == null ? 1 : attemptNumber;

        Submission__c env = lookupParent(callback.Name);

        // Per-source eventType translation when the parent is still
        // resolvable — see RI_CallbackEventTypeMapSelector. When the parent
        // is already gone (the common case for delete events), there's no
        // source to look up so eventType falls back to the dotted default.
        // Only `eventType` is mapped; `event` stays in the canonical
        // dotted lowercase form (submission.deleted) regardless of source.
        String source = (env != null) ? env.Source__c : null;
        String external = RI_CallbackEventTypeMapSelector.translate(source, callback.Event_Type__c);
        String effectiveEventType = String.isNotBlank(external) ? external : callback.Event_Type__c;

        Map<String, Object> body = new Map<String, Object>();
        body.put('event', 'submission.deleted');
        body.put('eventType', effectiveEventType);
        body.put('attemptNumber', attempt);
        body.put('timestamp', Datetime.now().getTime());

        if (env != null) {
            body.put('submissionId', env.Id);
            body.put('accountId', env.Account__c);
            if (env.Account__r != null) {
                body.put('legacyAccountId', env.Account__r.Legacy_AccountId__c);
            }
        } else {
            // Parent already deleted (expected for DELETE flow). Minimal
            // payload — receivers MUST treat callbackName as the correlation
            // key in this branch. The schedule path is responsible for any
            // richer context (pre-staged on the callback row).
            body.put('callbackName', callback.Name);
        }
        return JSON.serialize(body, true);
    }

    private static Submission__c lookupParent(String callbackName) {
        List<Submission__c> rows = [
            SELECT Id, Account__c, Account__r.Legacy_AccountId__c, Source__c
            FROM Submission__c
            WHERE Callback_Name__c = :callbackName
            LIMIT 1
        ];
        return rows.isEmpty() ? null : rows[0];
    }
}
