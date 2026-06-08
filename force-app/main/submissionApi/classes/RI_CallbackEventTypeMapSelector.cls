/**
 * @description Selector for RI_Callback_Event_Type_Map__mdt — the per-source
 *              translation table mapping our internal callback event constants
 *              (e.g. SUBMISSION.CREATED) to partner-facing strings (e.g.
 *              SUBMISSION_CREATED for Agency Height).
 *
 *              Lookup is keyed on the composite (Source, Internal_Event_Type)
 *              pair. translate() returns the external string when a mapping
 *              exists, or null when there's no row — callers fall back to the
 *              internal value, which preserves the historical dotted form for
 *              any source that hasn't been configured.
 *
 *              Rows are loaded once per Apex transaction into a static map.
 *              Tests override the cache via overrideCache() to avoid relying
 *              on CMT seed visibility during a test run.
 */
public with sharing class RI_CallbackEventTypeMapSelector {
    private static final String KEY_SEP = '|';

    @TestVisible
    private static Map<String, String> cache;

    /**
     * @description Look up the partner-facing event type for a (source,
     *              internalEventType) pair. Returns null when either input is
     *              blank or no active mapping exists.
     */
    public static String translate(String source, String internalEventType) {
        if (String.isBlank(source) || String.isBlank(internalEventType)) {
            return null;
        }
        if (cache == null) {
            load();
        }
        return cache.get(key(source, internalEventType));
    }

    @TestVisible
    private static void load() {
        cache = new Map<String, String>();
        for (RI_Callback_Event_Type_Map__mdt row : [
            SELECT Source__c, Internal_Event_Type__c, External_Event_Type__c
            FROM RI_Callback_Event_Type_Map__mdt
            WHERE Active__c = TRUE
        ]) {
            if (String.isBlank(row.Source__c) || String.isBlank(row.Internal_Event_Type__c)) {
                continue;
            }
            cache.put(key(row.Source__c, row.Internal_Event_Type__c), row.External_Event_Type__c);
        }
    }

    @TestVisible
    private static String key(String source, String internalEventType) {
        // Pipe is a safe separator — neither Source__c nor Internal_Event_Type__c
        // is expected to contain it (both are picklist-like CMT values).
        return source + KEY_SEP + internalEventType;
    }

    /**
     * @description Test-only escape hatch. Lets tests inject mappings without
     *              relying on CMT seed visibility in the test run. Pass a map
     *              keyed on the same string format `key()` produces.
     */
    @TestVisible
    private static void overrideCache(Map<String, String> overrides) {
        cache = overrides == null ? new Map<String, String>() : overrides;
    }

    /**
     * @description Convenience for tests — build a cache entry without
     *              exposing the key format to test code.
     */
    @TestVisible
    private static Map<String, String> buildOverride(
        String source,
        String internalEventType,
        String externalEventType
    ) {
        Map<String, String> m = new Map<String, String>();
        m.put(key(source, internalEventType), externalEventType);
        return m;
    }
}
