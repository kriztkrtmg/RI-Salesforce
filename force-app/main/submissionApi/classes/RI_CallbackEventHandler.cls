/**
 * @description Contract for per-event-type callback handlers. The dispatcher
 *              looks up the implementation class via RI_Callback_Event_Handler__mdt
 *              by Event_Type__c, instantiates it with Type.forName().newInstance(),
 *              casts to this interface, and invokes the lifecycle methods around
 *              the HTTP send.
 *
 *              Implementations MUST be stateless and have a public no-arg
 *              constructor — `Type.newInstance()` only supports that signature.
 *              State (record context, attempt number) is passed through the
 *              method parameters.
 *
 *              See docs/openapi/cap-callback-refactor-plan.md for the full
 *              event-driven model.
 */
public interface RI_CallbackEventHandler {
    /**
     * @description Builds the JSON body that gets POSTed to the receiver.
     *              Called once per delivery attempt (so transient context like
     *              attemptNumber can affect the payload — e.g., for an
     *              attempt counter in the body).
     * @param callback The RI_Callback__c row being dispatched
     * @param attemptNumber The 1-based attempt about to be sent
     * @return JSON string body, or null to abandon the callback
     */
    String buildPayload(RI_Callback__c callback, Integer attemptNumber);

    /**
     * @description Resolves the Named Credential API name to use for this
     *              dispatch. The handler queries its parent record (the same
     *              SObject it owns for buildPayload), reads the partner
     *              identifier from there, and delegates to RI_CallbackRouter.
     *              Late-binding: admin updates to the routing CMT apply to
     *              in-flight retries.
     * @return NC API name, or null when no mapping exists / parent is gone
     *         (dispatcher fires the callout without an auth header per spec)
     */
    String resolveNamedCredential(RI_Callback__c callback);

    /**
     * @description Post-success hook fired after a 2xx response is received.
     *              Use it to update parent record state (e.g., set the
     *              parent's "callback delivered" flag) or trigger downstream
     *              work. Should be idempotent — the dispatcher only invokes
     *              it on the transition to `delivered`, but defensive callers
     *              are still cheap insurance.
     */
    void onDelivered(RI_Callback__c callback, HttpResponse response);

    /**
     * @description Post-abandon hook fired when Status__c transitions to
     *              `abandoned` (max attempts reached or unrecoverable error
     *              like a missing handler row). Use it for alerting or
     *              compensating actions.
     */
    void onAbandoned(RI_Callback__c callback);
}
