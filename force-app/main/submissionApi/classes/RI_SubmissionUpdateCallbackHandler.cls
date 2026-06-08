/**
 * @description Handler for all post-CREATE Submission callback events:
 *              SUBMISSION.UPDATED, SUBMISSION.DELETED, and the per-status
 *              transitions (CLAIMED, INFO_REQUESTED, QUOTE_SENT,
 *              BIND_REQUESTED, BOUND, LOST, EXPIRED).
 *
 *              All event types route to this handler via
 *              RI_Callback_Event_Handler__mdt. The handler reverse-looks-up
 *              the parent Submission via Callback_Name__c and emits a full
 *              per-policy snapshot. The receiver routes by `eventType`.
 *
 *              Payload shape (status events):
 *              {
 *                "event":         "submission.claimed",
 *                "eventType":     "SUBMISSION.CLAIMED",
 *                "submissionId":  "a0X...",
 *                "accountId":     "001...",
 *                "xSubmissionId": "AH-12345",
 *                "status":        "completed",
 *                "source":        "agency_height",
 *                "channel":       "API",
 *                "agentCode":     "AGT-001",
 *                "submittedAt":   "...",
 *                "policies": [
 *                  {
 *                    "policyId":     "a01...",
 *                    "xPolicyId":    "AH-POLICY-001",
 *                    "status":       "Claimed",
 *                    "policyStatus": "Quoting"
 *                  }, ...
 *                ],
 *                "policyOutcomes": [...],
 *                "attemptNumber": 1,
 *                "timestamp":     1716800000000
 *              }
 *
 *              Legacy SUBMISSION.UPDATED / SUBMISSION.DELETED keep the same
 *              outer shape — `policies` is included whenever there are link
 *              rows so receivers get a uniform contract regardless of the
 *              triggering event.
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
        List<RI_Submission_Policy_Status__c> links = RI_SubmissionPolicyStatusSelector.bySubmissionId(env.Id);

        // Per-source eventType translation. RI_Callback_Event_Type_Map__mdt
        // lets partners receive their own `eventType` convention without
        // code changes — e.g. Agency_Height + SUBMISSION.CREATED →
        // SUBMISSION_CREATED. Only `eventType` is mapped; the lowercase
        // `event` field stays in the canonical dotted form (submission.<x>)
        // since it's the human-readable / log-grep variant.
        String external = RI_CallbackEventTypeMapSelector.translate(env.Source__c, callback.Event_Type__c);
        String effectiveEventType = String.isNotBlank(external) ? external : callback.Event_Type__c;

        Map<String, Object> body = new Map<String, Object>();
        body.put('event', deriveEventName(callback.Event_Type__c));
        body.put('eventType', effectiveEventType);
        body.put('submissionId', env.Id);
        body.put('accountId', env.Account__c);
        if (env.Account__r != null) {
            body.put('legacyAccountId', env.Account__r.Legacy_AccountId__c);
        }
        body.put('xSubmissionId', externalSubmissionId(links));
        body.put('status', env.Status__c);
        body.put('source', env.Source__c);
        body.put('channel', env.Channel__c);
        body.put('agentCode', env.Agent_Code__c);
        body.put('submittedAt', env.Submitted_At__c);
        body.put('policies', buildPolicies(links));
        body.put('policyOutcomes', parseJsonSafe(env.Policy_Outcomes_JSON__c));
        body.put('attemptNumber', attempt);
        body.put('timestamp', Datetime.now().getTime());
        return JSON.serialize(body, true);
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

    private static String deriveEventName(String eventType) {
        if (String.isBlank(eventType)) {
            return null;
        }
        // SUBMISSION.CLAIMED → submission.claimed
        return eventType.toLowerCase();
    }

    private static String externalSubmissionId(List<RI_Submission_Policy_Status__c> links) {
        if (links == null) {
            return null;
        }
        for (RI_Submission_Policy_Status__c link : links) {
            if (String.isNotBlank(link.External_Submission_Id__c)) {
                return link.External_Submission_Id__c;
            }
        }
        return null;
    }

    private static List<Map<String, Object>> buildPolicies(List<RI_Submission_Policy_Status__c> links) {
        List<Map<String, Object>> out = new List<Map<String, Object>>();
        if (links == null || links.isEmpty()) {
            return out;
        }
        for (RI_Submission_Policy_Status__c link : links) {
            Map<String, Object> entry = new Map<String, Object>();
            entry.put('policyId', link.Policy__c);
            if (String.isNotBlank(link.External_Policy_Id__c)) {
                entry.put('xPolicyId', link.External_Policy_Id__c);
            }
            entry.put('status', link.Status__c);
            if (link.Policy__r != null) {
                entry.put('policyStatus', link.Policy__r.VRNA__Status__c);
            }
            out.add(entry);
        }
        return out;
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
