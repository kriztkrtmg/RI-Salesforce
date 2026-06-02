/**
 * @description Abstract convenience base for RI_CallbackEventHandler. Provides
 *              no-op defaults for onDelivered and onAbandoned so handler
 *              implementations only need to override buildPayload (and any
 *              lifecycle hook that actually matters for their event).
 *
 *              Subclasses MUST keep a public no-arg constructor — the
 *              dispatcher instantiates handlers via Type.newInstance().
 */
public abstract class RI_CallbackEventHandlerBase implements RI_CallbackEventHandler {
    public abstract String buildPayload(RI_Callback__c callback, Integer attemptNumber);

    public virtual String resolveNamedCredential(RI_Callback__c callback) {
        // Default: no NC → dispatcher fires the callout without an auth
        // header. Concrete handlers override when their parent record
        // carries a partner identifier (Submission.Source__c, etc.) that
        // can be routed via RI_CallbackRouter.
        return null;
    }

    public virtual void onDelivered(RI_Callback__c callback, HttpResponse response) {
        // Default: nothing. Override to update parent state or kick off
        // downstream work.
    }

    public virtual void onAbandoned(RI_Callback__c callback) {
        // Default: nothing. Override to alert or compensate.
    }
}
