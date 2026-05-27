/**
 * @description Creates the Submission_Callback__c record for an outbound webhook
 *              delivery and (post-finalize) enqueues the dispatcher for any
 *              pending rows. The allowlist (CAP_Webhook_Endpoint__mdt) gates
 *              both: URLs whose hostname is not active are silently skipped at
 *              schedule time so callers can't trigger arbitrary outbound traffic.
 */
public with sharing class RI_CapCallbackService {
    /**
     * @description Records a pending delivery attempt for the given submission.
     *              Returns null (without writing) when the URL is blank or its
     *              hostname is not on the active CAP_Webhook_Endpoint__mdt
     *              allowlist — preventing arbitrary outbound traffic.
     * @param submissionId Master record on Submission__c
     * @param callbackUrl Destination URL the caller wants notified
     * @return Id of the new Submission_Callback__c, or null if skipped
     */
    public static Id schedulePending(Id submissionId, String callbackUrl) {
        if (submissionId == null || String.isBlank(callbackUrl)) {
            return null;
        }
        if (!RI_CapWebhookAllowlist.isAllowed(callbackUrl)) {
            return null;
        }
        Submission_Callback__c cb = new Submission_Callback__c();
        cb.Submission__c = submissionId;
        cb.URL__c = callbackUrl;
        cb.Status__c = 'pending';
        cb.Attempt_Number__c = 1;
        Database.insert(cb, true);
        return cb.Id;
    }

    /**
     * @description Enqueues dispatchers for every `pending` callback row on a
     *              submission. Called from RI_CapPolicyQueueable.finalizeEnvelope
     *              after the submission Status__c is updated, so receivers learn
     *              about completed/partial/failed envelopes as soon as the
     *              policy ingestion finishes.
     * @return number of rows enqueued (0 when none pending)
     */
    public static Integer enqueueForSubmission(Id submissionId) {
        if (submissionId == null) {
            return 0;
        }
        List<Submission_Callback__c> pending = [
            SELECT Id
            FROM Submission_Callback__c
            WHERE Submission__c = :submissionId AND Status__c = 'pending'
        ];
        for (Submission_Callback__c row : pending) {
            RI_CapWebhookDispatcher.enqueue(row.Id);
        }
        return pending.size();
    }

    /**
     * @description Reads the Submission_Callback__c rows for a submission and
     *              returns lightweight summaries suitable for embedding in a
     *              GET response. Heavy fields (Request_Payload__c,
     *              Response_Body__c) are intentionally omitted — they can be
     *              tens of KB each, and a list endpoint shouldn't bloat every
     *              response with them. A focused per-callback detail endpoint
     *              can expose them later if needed.
     * @param submissionId Submission__c Id whose callbacks to load. Null returns null.
     * @return List of attempt summaries (most recent attempt first), or null
     *         when submissionId is blank / no rows exist.
     */
    public static List<Map<String, Object>> load(Id submissionId) {
        if (submissionId == null) {
            return null;
        }
        List<Submission_Callback__c> rows = [
            SELECT
                Id,
                URL__c,
                Status__c,
                Attempt_Number__c,
                HTTP_Status_Code__c,
                Last_Attempted_At__c,
                Next_Retry_At__c,
                Delivered_At__c,
                Error_Message__c
            FROM Submission_Callback__c
            WHERE Submission__c = :submissionId
            ORDER BY Attempt_Number__c DESC, CreatedDate DESC
        ];
        if (rows.isEmpty()) {
            return null;
        }
        List<Map<String, Object>> out = new List<Map<String, Object>>();
        for (Submission_Callback__c r : rows) {
            Map<String, Object> entry = new Map<String, Object>();
            entry.put('callbackId', r.Id);
            entry.put('url', r.URL__c);
            entry.put('status', r.Status__c);
            entry.put('attemptNumber', r.Attempt_Number__c);
            entry.put('httpStatusCode', r.HTTP_Status_Code__c);
            entry.put('lastAttemptedAt', r.Last_Attempted_At__c);
            entry.put('nextRetryAt', r.Next_Retry_At__c);
            entry.put('deliveredAt', r.Delivered_At__c);
            entry.put('errorMessage', r.Error_Message__c);
            out.add(entry);
        }
        return out;
    }
}
