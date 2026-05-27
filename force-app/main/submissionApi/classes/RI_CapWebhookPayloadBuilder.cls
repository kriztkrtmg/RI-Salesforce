/**
 * @description Assembles the JSON body that gets POSTed to a receiver when a
 *              Submission__c finishes processing. The payload is intentionally
 *              lightweight — it's a notification, not a full snapshot.
 *              Receivers should call back to GET /api/v2/cap/{accountId}
 *              for the complete envelope.
 *
 *              Shape:
 *              {
 *                "event":           "submission.completed",
 *                "submissionId":    "a0X...",
 *                "accountId":       "001...",
 *                "legacyAccountId": "acc-123",
 *                "status":          "completed",
 *                "source":          "agency_height",
 *                "agentCode":       "AGT-001",
 *                "policyOutcomes":  [...],
 *                "attemptNumber":   1,
 *                "timestamp":       1716800000000
 *              }
 */
public with sharing class RI_CapWebhookPayloadBuilder {
    /**
     * @description Builds the JSON body for a single delivery attempt. Reads
     *              the Submission__c + linked Account legacy id with a single
     *              SOQL so callers only pay one query per dispatch.
     */
    public static String build(Id submissionId, Integer attemptNumber) {
        if (submissionId == null) {
            return null;
        }
        List<Submission__c> envs = [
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
            WHERE Id = :submissionId
            LIMIT 1
        ];
        if (envs.isEmpty()) {
            return null;
        }
        Submission__c env = envs[0];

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
        body.put('attemptNumber', attemptNumber == null ? 1 : attemptNumber);
        body.put('timestamp', Datetime.now().getTime());

        return JSON.serialize(body, true);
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
