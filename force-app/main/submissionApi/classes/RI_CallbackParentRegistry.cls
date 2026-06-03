/**
 * @description Factory + registry for RI_CallbackParentAdapter instances.
 *              `RI_CallbackService` calls forParentId(...) with a parent
 *              record's SF Id; the registry resolves the SObject API name
 *              via Schema describe and returns the adapter (or null when no
 *              adapter is registered for that type).
 *
 *              Adapters are cached as singletons per transaction — the
 *              adapter contract requires them to be stateless, so reusing
 *              one instance across many calls is safe.
 *
 *              Adding a new parent type: implement
 *              RI_CallbackParentAdapter for it, then add one line to the
 *              `register()` initializer below. No other changes.
 */
public with sharing class RI_CallbackParentRegistry {
    @TestVisible
    private static Map<String, RI_CallbackParentAdapter> adapters;

    /**
     * @description Returns the adapter for the SObject type that owns the
     *              given record Id, or null when no adapter is registered.
     */
    public static RI_CallbackParentAdapter forParentId(Id parentId) {
        if (parentId == null) {
            return null;
        }
        String objectName = parentId.getSObjectType().getDescribe().getName();
        return forObjectName(objectName);
    }

    /**
     * @description Returns the adapter registered for the given SObject API
     *              name (e.g. "Submission__c"), or null when none.
     */
    public static RI_CallbackParentAdapter forObjectName(String objectName) {
        if (String.isBlank(objectName)) {
            return null;
        }
        if (adapters == null) {
            adapters = register();
        }
        return adapters.get(objectName);
    }

    /**
     * @description Test seam — replace the static registry with an arbitrary
     *              map so tests can swap in mock adapters without touching
     *              production registrations.
     */
    @TestVisible
    private static void overrideAdapters(Map<String, RI_CallbackParentAdapter> seed) {
        adapters = seed == null ? new Map<String, RI_CallbackParentAdapter>() : seed;
    }

    /**
     * @description Builds the registry. Add one line per parent type.
     */
    private static Map<String, RI_CallbackParentAdapter> register() {
        Map<String, RI_CallbackParentAdapter> out = new Map<String, RI_CallbackParentAdapter>();
        addAdapter(out, new RI_SubmissionCallbackAdapter());
        // Future parent types go here, e.g.:
        //   addAdapter(out, new RI_CarrierAppointmentCallbackAdapter());
        return out;
    }

    private static void addAdapter(Map<String, RI_CallbackParentAdapter> registry, RI_CallbackParentAdapter adapter) {
        if (adapter == null) {
            return;
        }
        String name = adapter.getParentObjectName();
        if (String.isNotBlank(name)) {
            registry.put(name, adapter);
        }
    }
}
