/**
 * @description Strategy interface for building a callback payload body.
 *
 * One implementation per event type, named in
 * `RI_CallbackTriggerConfig__mdt.Payload_Builder__c` and instantiated
 * dynamically by `RI_CallbackDeliveryJob`. Keeping payload shaping behind this
 * interface means adding a new event type is a new builder class + one CMDT
 * row — no change to the dispatcher or delivery job.
 *
 * Part of the generic `RI_Callback*` framework currently housed in marketsApi;
 * extractable to a dedicated module later.
 */
public interface RI_CallbackPayloadBuilder {
    /**
     * @description Build the JSON-serializable payload for one callback delivery.
     * @param oldRecord     The pre-update SObject snapshot (Trigger.oldMap value); may be null
     *                      for non-update events.
     * @param newRecord     The post-update SObject snapshot (Trigger.newMap value).
     * @param subscription  The Callback__c subscription being delivered (for correlation ids etc.).
     * @return              A map serialized to the request body by the delivery job.
     */
    Map<String, Object> build(SObject oldRecord, SObject newRecord, Callback__c subscription);
}
