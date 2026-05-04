/**
 * @description Builds webhook payloads and enqueues delivery via RI_SubmissionWebhookQueueable.
 *              Fires three event types:
 *                - policy.completed  (after a policy upserts successfully)
 *                - policy.failed     (on Queueable failure for a policy)
 *                - submission.completed (after the last policy, regardless of per-policy outcome)
 *              Signature: HMAC-SHA256(body) using Quote_Request__c.Callback_Secret__c if set.
 */
public without sharing class RI_SubmissionWebhookService {
    public static final Integer MAX_ATTEMPTS = 3;
    public static final String HEADER_SIGNATURE = 'X-Renegade-Signature';
    public static final String HEADER_EVENT = 'X-Renegade-Event';
    public static final String HEADER_DELIVERY_ID = 'X-Renegade-Delivery';

    /**
     * @description Delay in minutes before the nth attempt (1-indexed).
     *              Attempt 1 runs immediately (0 min), retries use 1 → 5 → 30 minutes.
     */
    public static Integer delayMinutesForAttempt(Integer attempt) {
        if (attempt <= 1) {
            return 0;
        }
        if (attempt == 2) {
            return 1;
        }
        if (attempt == 3) {
            return 5;
        }
        return 30;
    }

    /**
     * @description Enqueues a webhook delivery. Attempt 1 runs immediately; retries chain
     *              themselves via the Queueable using delayMinutesForAttempt.
     */
    public static Id enqueueDelivery(
        Id envelopeId,
        String submissionId,
        String eventName,
        Map<String, Object> data,
        Integer attempt
    ) {
        if (envelopeId == null || String.isBlank(eventName)) {
            return null;
        }
        String deliveryId = newDeliveryId();
        String body = buildPayload(eventName, submissionId, deliveryId, data);
        RI_SubmissionWebhookQueueable job = new RI_SubmissionWebhookQueueable(
            envelopeId,
            deliveryId,
            eventName,
            body,
            attempt
        );
        Integer delay = delayMinutesForAttempt(attempt);
        if (delay > 0) {
            return System.enqueueJob(job, delay);
        }
        return System.enqueueJob(job);
    }

    /**
     * @description Builds the webhook JSON body.
     */
    public static String buildPayload(
        String eventName,
        String submissionId,
        String deliveryId,
        Map<String, Object> data
    ) {
        Map<String, Object> envelope = new Map<String, Object>();
        envelope.put('event', eventName);
        envelope.put('deliveryId', deliveryId);
        envelope.put('submissionId', submissionId);
        envelope.put('deliveredAt', Datetime.now().formatGmt('yyyy-MM-dd\'T\'HH:mm:ss.SSS\'Z\''));
        envelope.put('data', data);
        return JSON.serialize(envelope);
    }

    /**
     * @description Computes hex-encoded HMAC-SHA256 of body with the given secret.
     */
    public static String sign(String body, String secret) {
        if (String.isBlank(body) || String.isBlank(secret)) {
            return null;
        }
        Blob mac = Crypto.generateMac('HmacSHA256', Blob.valueOf(body), Blob.valueOf(secret));
        return 'sha256=' + EncodingUtil.convertToHex(mac);
    }

    private static String newDeliveryId() {
        Blob random = Crypto.generateAesKey(128);
        String hex = EncodingUtil.convertToHex(random);
        return 'dlv-' +
            hex.substring(0, 8) +
            '-' +
            hex.substring(8, 12) +
            '-' +
            hex.substring(12, 16) +
            '-' +
            hex.substring(16, 20) +
            '-' +
            hex.substring(20, 32);
    }
}
