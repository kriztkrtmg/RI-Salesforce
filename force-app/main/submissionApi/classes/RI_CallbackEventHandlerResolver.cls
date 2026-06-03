/**
 * @description Looks up the RI_CallbackEventHandler implementation for a given
 *              Event_Type__c by reading RI_Callback_Event_Handler__mdt. Caches
 *              the CMT in a static map per transaction so repeated lookups
 *              inside one dispatcher run don't re-issue SOQL.
 *
 *              Returns null when no active CMT row matches; the dispatcher
 *              treats that as an abandon condition with an explicit error
 *              message so misconfiguration never silently drops a callback.
 */
public with sharing class RI_CallbackEventHandlerResolver {
    /** @description Transaction-scoped cache keyed by uppercase event type. */
    @TestVisible
    private static Map<String, RI_Callback_Event_Handler__mdt> cache;

    /**
     * @description Returns the handler instance for the given event type,
     *              or null when no active mapping exists or the class fails
     *              to instantiate.
     */
    public static RI_CallbackEventHandler resolve(String eventType) {
        if (String.isBlank(eventType)) {
            return null;
        }
        RI_Callback_Event_Handler__mdt row = lookupRow(eventType);
        if (row == null || row.Active__c != true) {
            return null;
        }
        try {
            Type t = Type.forName(row.Handler_Class__c);
            if (t == null) {
                return null;
            }
            Object instance = t.newInstance();
            if (instance instanceof RI_CallbackEventHandler) {
                return (RI_CallbackEventHandler) instance;
            }
            return null;
        } catch (Exception ignored) {
            return null;
        }
    }

    /**
     * @description Test seam — replace the cache with an arbitrary map so
     *              tests can simulate handler mappings without inserting
     *              Custom Metadata rows (which can't be inserted from Apex
     *              in test context). Production code never calls this.
     */
    @TestVisible
    private static void overrideCache(Map<String, RI_Callback_Event_Handler__mdt> seed) {
        cache = seed == null ? new Map<String, RI_Callback_Event_Handler__mdt>() : seed;
    }

    private static RI_Callback_Event_Handler__mdt lookupRow(String eventType) {
        if (cache == null) {
            primeCache();
        }
        return cache.get(eventType.toUpperCase());
    }

    private static void primeCache() {
        cache = new Map<String, RI_Callback_Event_Handler__mdt>();
        try {
            for (RI_Callback_Event_Handler__mdt row : [
                SELECT DeveloperName, Event_Type__c, Handler_Class__c, Active__c
                FROM RI_Callback_Event_Handler__mdt
            ]) {
                if (String.isNotBlank(row.Event_Type__c)) {
                    cache.put(row.Event_Type__c.toUpperCase(), row);
                }
            }
        } catch (Exception ignored) {
            // CMT read should never fail in practice; an empty cache is the
            // safe default (every resolve() returns null → abandon).
        }
    }
}
