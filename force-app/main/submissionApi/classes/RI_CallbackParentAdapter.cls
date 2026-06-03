/**
 * @description Per-parent-type contract for the generic callback layer.
 *              `RI_CallbackService` is parent-type-agnostic; every operation
 *              that needs to read or write the parent record (lookup the
 *              registered callback name, back-link the auto-numbered Name
 *              after insert) goes through this adapter.
 *
 *              Adding a new parent type to the callback system requires:
 *              1. Add a Callback_Name__c-equivalent text field on the parent
 *                 SObject (parent owns the link to the callback row).
 *              2. Implement RI_CallbackParentAdapter for that SObject.
 *              3. Register the new adapter in RI_CallbackParentRegistry.
 *              4. Wire the schedule call from wherever creates the parent.
 *              No changes to RI_CallbackService are required.
 *
 *              Implementations MUST have a public no-arg constructor — the
 *              registry caches a single instance and reuses it across calls.
 *              They MUST be stateless and side-effect-free outside of the
 *              writeCallbackName operation.
 *
 *              See docs/openapi/cap-callback-refactor-plan.md.
 */
public interface RI_CallbackParentAdapter {
    /**
     * @description The API name of the parent SObject this adapter handles
     *              (e.g. "Submission__c"). Used by the registry to key the
     *              adapter map and to disambiguate at runtime.
     */
    String getParentObjectName();

    /**
     * @description Reads the parent record's callback-reference field and
     *              returns the Name of the linked RI_Callback__c row (or
     *              null when the parent has no callback registered).
     */
    String readCallbackName(Id parentId);

    /**
     * @description Writes the supplied callback Name onto the parent record's
     *              callback-reference field. Called by RI_CallbackService
     *              immediately after the RI_Callback__c row is inserted —
     *              inside the same savepoint, so a failure here rolls back
     *              the callback insert too.
     */
    void writeCallbackName(Id parentId, String callbackName);
}
