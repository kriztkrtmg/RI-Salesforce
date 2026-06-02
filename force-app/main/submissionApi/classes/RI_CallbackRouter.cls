/**
 * @description Resolves a partner source identifier (matching
 *              Submission__c.Source__c) to the Named Credential API name that
 *              should authenticate outbound callbacks for that partner.
 *              Lookup is against RI_Callback_Source_Routing__mdt with a
 *              transaction-scoped cache.
 *
 *              Returns null when no active CMT row matches the source. The
 *              dispatcher treats null as "send without an auth header" per
 *              the spec — partners without M2M credentials still receive
 *              their callbacks.
 *
 *              The Named Credential itself holds the actual OAuth client
 *              credentials / bearer token. This router only stores the
 *              source → NC name mapping (no secrets).
 */
public with sharing class RI_CallbackRouter {
    /** @description Transaction-scoped cache keyed by lower-cased source. */
    @TestVisible
    private static Map<String, RI_Callback_Source_Routing__mdt> cache;

    /**
     * @description Returns the Named Credential API name configured for the
     *              given partner source, or null when no active mapping
     *              exists.
     */
    public static String resolveByPartnerSource(String source) {
        if (String.isBlank(source)) {
            return null;
        }
        RI_Callback_Source_Routing__mdt row = lookupRow(source);
        if (row == null || row.Active__c != true) {
            return null;
        }
        return String.isBlank(row.Named_Credential__c) ? null : row.Named_Credential__c;
    }

    /**
     * @description Test seam — see RI_CallbackEventHandlerResolver.overrideCache.
     */
    @TestVisible
    private static void overrideCache(Map<String, RI_Callback_Source_Routing__mdt> seed) {
        cache = seed == null ? new Map<String, RI_Callback_Source_Routing__mdt>() : seed;
    }

    private static RI_Callback_Source_Routing__mdt lookupRow(String source) {
        if (cache == null) {
            primeCache();
        }
        return cache.get(source.toLowerCase());
    }

    private static void primeCache() {
        cache = new Map<String, RI_Callback_Source_Routing__mdt>();
        try {
            for (RI_Callback_Source_Routing__mdt row : [
                SELECT DeveloperName, Source__c, Named_Credential__c, Active__c
                FROM RI_Callback_Source_Routing__mdt
            ]) {
                if (String.isNotBlank(row.Source__c)) {
                    cache.put(row.Source__c.toLowerCase(), row);
                }
            }
        } catch (Exception ignored) {
            // CMT read should never fail in practice; an empty cache is the
            // safe default (every resolve() returns null → no-auth callout).
        }
    }
}
