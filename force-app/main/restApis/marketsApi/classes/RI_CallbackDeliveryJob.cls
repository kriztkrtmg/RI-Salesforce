/**
 * @description Queueable that delivers one callback to a partner endpoint (§7.5).
 *
 * Per execution:
 *   1. Re-query the Callback__c subscription (fresh Failure_Count__c etc.).
 *   2. Build the body via the configured `RI_CallbackPayloadBuilder`
 *      (dynamic `Type.forName(...).newInstance()`).
 *   3. HMAC-SHA256 sign the body with the partner secret resolved by Source__c
 *      (RNG_Partner_Secret__mdt) and POST via `RI_HttpCalloutUtility`.
 *   4. On success (no callout exception) → Status__c='Delivered',
 *      Last_Delivered_At__c=now, Failure_Count__c=0.
 *      On failure → increment Failure_Count__c, set Last_Failure_Reason__c /
 *      Last_Attempt_At__c; if < MAX_ATTEMPTS re-enqueue, else Status__c='Failed'
 *      and log to RI_Log__c.
 *
 * NOTE ON BACKOFF: timed re-enqueue delay (System.enqueueJob with a delay) is
 * not available on API 59. We re-enqueue immediately on transient failure up to
 * MAX_ATTEMPTS; true exponential backoff should be handled by a scheduled reaper
 * that re-drives Pending/Failed subscriptions. See README follow-ups.
 *
 * Part of the generic `RI_Callback*` framework currently housed in marketsApi.
 */
public with sharing class RI_CallbackDeliveryJob implements Queueable, Database.AllowsCallouts {
    private static final Integer MAX_ATTEMPTS = 3;

    private final Id callbackId;
    private final String payloadBuilderClass;
    private final SObject oldRecord;
    private final SObject newRecord;

    /**
     * @description Construct a delivery job.
     * @param callbackId           Callback__c subscription Id to deliver.
     * @param payloadBuilderClass  Apex class name implementing RI_CallbackPayloadBuilder.
     * @param oldRecord            Pre-update watched-record snapshot (for previousStatus); may be null.
     * @param newRecord            Post-update watched-record snapshot.
     */
    public RI_CallbackDeliveryJob(Id callbackId, String payloadBuilderClass, SObject oldRecord, SObject newRecord) {
        this.callbackId = callbackId;
        this.payloadBuilderClass = payloadBuilderClass;
        this.oldRecord = oldRecord;
        this.newRecord = newRecord;
    }

    /**
     * @description Queueable entry point. Builds, signs, and POSTs the callback, then records
     *              the delivery outcome on the subscription.
     * @param context  Queueable context (unused).
     */
    public void execute(QueueableContext context) {
        try {
            Logger.info('Delivering callback ' + this.callbackId + ' via builder ' + this.payloadBuilderClass);
            Callback__c subscription = loadSubscription();
            if (subscription == null) {
                Logger.warn('Callback ' + this.callbackId + ' no longer exists; skipping delivery');
                return;
            }

            String body;
            try {
                body = JSON.serialize(buildPayload(subscription));
            } catch (Exception e) {
                Logger.error('Payload build failed for callback ' + this.callbackId + ': ' + e.getMessage(), e);
                recordFailure(subscription, 'Payload build error: ' + e.getMessage());
                return;
            }

            try {
                postCallback(subscription, body);
                recordSuccess(subscription);
            } catch (Exception e) {
                Logger.error('Delivery failed for callback ' + this.callbackId + ': ' + e.getMessage(), e);
                recordFailure(subscription, truncate('Delivery error: ' + e.getMessage(), 255));
            }
        } finally {
            Logger.saveLog();
        }
    }

    /**
     * @description Re-query the subscription so we operate on its current state.
     * @return  The Callback__c, or null if it was deleted between enqueue and execute.
     */
    private Callback__c loadSubscription() {
        List<Callback__c> rows = [
            SELECT
                Id,
                Source__c,
                Callback_URL__c,
                Signature_Scheme__c,
                Event_Type__c,
                External_Reference_Id__c,
                Failure_Count__c
            FROM Callback__c
            WHERE Id = :this.callbackId
            LIMIT 1
        ];
        return rows.isEmpty() ? null : rows[0];
    }

    /**
     * @description Instantiate the configured payload builder and build the body map.
     * @param subscription  The subscription being delivered.
     * @return              The payload map.
     */
    private Map<String, Object> buildPayload(Callback__c subscription) {
        Type builderType = Type.forName(this.payloadBuilderClass);
        if (builderType == null) {
            throw new CallbackDeliveryException('Unknown payload builder: ' + this.payloadBuilderClass);
        }
        RI_CallbackPayloadBuilder builder = (RI_CallbackPayloadBuilder) builderType.newInstance();
        return builder.build(this.oldRecord, this.newRecord, subscription);
    }

    /**
     * @description Sign and POST the callback body to the partner endpoint via RI_HttpCalloutUtility.
     *              Throws on a non-2xx response (the utility raises an exception for non-200/201),
     *              which the caller treats as a delivery failure.
     * @param subscription  The subscription (URL, source, signature scheme).
     * @param body          The serialized request body.
     */
    private void postCallback(Callback__c subscription, String body) {
        Map<String, Object> headers = new Map<String, Object>{
            'Content-Type' => 'application/json',
            'X-Renegade-Event' => subscription.Event_Type__c,
            'X-Renegade-Callback-Id' => String.valueOf(subscription.Id)
        };

        if (subscription.Signature_Scheme__c == 'HMAC-SHA256') {
            String secret = resolveSecret(subscription.Source__c);
            String signature = RI_CallbackSignature.hmacHex(body, secret);
            if (String.isNotBlank(signature)) {
                headers.put('X-Renegade-Signature', 'sha256=' + signature);
            }
        }

        RI_HttpCalloutUtilityParams params = new RI_HttpCalloutUtilityParams()
            .setUrlOrNamedCredential(subscription.Callback_URL__c)
            .setHeaderMap(headers)
            .setPayload(body)
            .setHttpBodyTypeEnum(RI_HttpBodyTypeEnum.STRING_TYPE);

        RI_HttpCalloutUtility.doPost(params);
    }

    /**
     * @description Resolve the per-partner HMAC secret by Source. SECURITY CAVEAT: reads a Text
     *              field on RNG_Partner_Secret__mdt today; production should use Protected CMDT or
     *              a Named Credential. See README follow-ups.
     * @param source  Callback__c.Source__c value.
     * @return        The secret string, or null when no matching partner config / blank source.
     */
    private String resolveSecret(String source) {
        if (String.isBlank(source)) {
            return null;
        }
        for (RNG_Partner_Secret__mdt partner : [
            SELECT HMAC_Secret__c
            FROM RNG_Partner_Secret__mdt
            WHERE Source__c = :source
            LIMIT 1
        ]) {
            return partner.HMAC_Secret__c;
        }
        return null;
    }

    /**
     * @description Mark a subscription delivered: Status__c='Delivered', Last_Delivered_At__c=now,
     *              Last_Attempt_At__c=now, Failure_Count__c=0.
     * @param subscription  The subscription to update.
     */
    private void recordSuccess(Callback__c subscription) {
        subscription.Status__c = 'Delivered';
        subscription.Last_Delivered_At__c = Datetime.now();
        subscription.Last_Attempt_At__c = Datetime.now();
        subscription.Failure_Count__c = 0;
        update subscription;
        Logger.info('Callback ' + subscription.Id + ' delivered successfully to ' + subscription.Callback_URL__c);
    }

    /**
     * @description Record a failed attempt: increment Failure_Count__c, set Last_Failure_Reason__c
     *              and Last_Attempt_At__c. Under MAX_ATTEMPTS → re-enqueue (status stays Pending);
     *              at/over MAX_ATTEMPTS → Status__c='Failed' and write a RI_Log__c row.
     * @param subscription  The subscription to update.
     * @param reason        Failure summary (≤255 chars).
     */
    private void recordFailure(Callback__c subscription, String reason) {
        Integer attempts = (subscription.Failure_Count__c == null ? 0 : subscription.Failure_Count__c.intValue()) + 1;
        subscription.Failure_Count__c = attempts;
        subscription.Last_Failure_Reason__c = reason;
        subscription.Last_Attempt_At__c = Datetime.now();

        Boolean exhausted = attempts >= MAX_ATTEMPTS;
        if (exhausted) {
            subscription.Status__c = 'Failed';
        }
        update subscription;
        Logger.warn('Callback ' + subscription.Id + ' attempt ' + attempts + '/' + MAX_ATTEMPTS + ' failed: ' + reason);

        if (exhausted) {
            logFinalFailure(subscription, reason);
        } else if (!Test.isRunningTest()) {
            Logger.info('Re-enqueuing callback ' + subscription.Id + ' for retry (attempt ' + (attempts + 1) + ')');
            // Re-enqueue for another attempt. Guarded out of tests because a test context
            // permits only a single chained enqueue and we assert on the first-attempt state.
            System.enqueueJob(
                new RI_CallbackDeliveryJob(subscription.Id, this.payloadBuilderClass, this.oldRecord, this.newRecord)
            );
        }
    }

    /**
     * @description Write a RI_Log__c row after retries are exhausted.
     * @param subscription  The failed subscription.
     * @param reason        The last failure reason.
     */
    private void logFinalFailure(Callback__c subscription, String reason) {
        RI_Log__c log = new RI_Log__c();
        log.SObject_Type__c = 'Callback__c';
        log.Record_ID__c = subscription.Id;
        log.Status__c = 'Failed';
        log.Description__c =
            'Callback delivery failed after ' +
            MAX_ATTEMPTS +
            ' attempts. Event=' +
            subscription.Event_Type__c +
            ', URL=' +
            subscription.Callback_URL__c +
            ', Reason=' +
            reason;
        insert log;
        Logger.error(
            'Callback ' +
                subscription.Id +
                ' permanently failed after ' +
                MAX_ATTEMPTS +
                ' attempts (RI_Log__c ' +
                log.Id +
                '). Event=' +
                subscription.Event_Type__c +
                ', Reason=' +
                reason
        );
    }

    /**
     * @description Truncate a string to a max length (safe for null).
     * @param value      Input string.
     * @param maxLength  Maximum length.
     * @return           Truncated string, or null when input is null.
     */
    private String truncate(String value, Integer maxLength) {
        if (value == null) {
            return null;
        }
        return value.length() > maxLength ? value.substring(0, maxLength) : value;
    }

    /**
     * @description Internal delivery error (e.g. unknown payload builder).
     */
    public class CallbackDeliveryException extends Exception {
    }
}
