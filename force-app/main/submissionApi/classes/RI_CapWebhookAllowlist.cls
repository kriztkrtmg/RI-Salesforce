/**
 * @description Resolves a callback URL to its CAP_Webhook_Endpoint__mdt row
 *              by hostname, gating outbound deliveries. Callers anywhere in
 *              the webhook pipeline (schedulePending, dispatcher pre-flight)
 *              go through this one helper so the trust decision is centralized.
 *
 *              Only HTTPS URLs are eligible; HTTP is rejected outright.
 *              Hostname comparison is case-insensitive; the metadata row's
 *              `Hostname__c` should be stored in lower-case for readability.
 */
public with sharing class RI_CapWebhookAllowlist {
    /**
     * @description Cache keyed by lower-cased hostname so repeated lookups
     *              inside one transaction don't re-issue the SOQL. The
     *              metadata set is small enough to load entirely in a single
     *              query the first time any caller asks.
     */
    @TestVisible
    private static Map<String, CAP_Webhook_Endpoint__mdt> cache;

    /**
     * @description Returns the matched, active endpoint for the given URL,
     *              or null when the URL is malformed, non-HTTPS, or its
     *              hostname is not on the allowlist.
     */
    public static CAP_Webhook_Endpoint__mdt resolve(String url) {
        String host = extractHost(url);
        if (String.isBlank(host)) {
            return null;
        }
        CAP_Webhook_Endpoint__mdt row = cacheLookup(host);
        if (row == null || row.Active__c != true) {
            return null;
        }
        return row;
    }

    /** @description True when the URL points to an active allowlisted host. */
    public static Boolean isAllowed(String url) {
        return resolve(url) != null;
    }

    /**
     * @description Returns the lower-cased host portion of an HTTPS URL, or
     *              null when the URL is missing, not HTTPS, or unparseable.
     *              Public so the dispatcher can echo a normalized host into
     *              logs without re-parsing.
     */
    public static String extractHost(String url) {
        if (String.isBlank(url)) {
            return null;
        }
        String trimmed = url.trim();
        if (!trimmed.toLowerCase().startsWith('https://')) {
            return null;
        }
        // Strip scheme; cut at the first / ? or # to isolate authority.
        String rest = trimmed.substring(8);
        Integer cutAt = rest.length();
        for (Integer i = 0; i < rest.length(); i++) {
            String ch = rest.substring(i, i + 1);
            if (ch == '/' || ch == '?' || ch == '#') {
                cutAt = i;
                break;
            }
        }
        String authority = rest.substring(0, cutAt);
        // Drop optional userinfo and port.
        Integer at = authority.indexOf('@');
        if (at >= 0) {
            authority = authority.substring(at + 1);
        }
        Integer colon = authority.indexOf(':');
        if (colon >= 0) {
            authority = authority.substring(0, colon);
        }
        if (String.isBlank(authority)) {
            return null;
        }
        return authority.toLowerCase();
    }

    private static CAP_Webhook_Endpoint__mdt cacheLookup(String host) {
        if (cache == null) {
            primeCache();
        }
        return cache.get(host);
    }

    private static void primeCache() {
        cache = new Map<String, CAP_Webhook_Endpoint__mdt>();
        try {
            for (CAP_Webhook_Endpoint__mdt row : [
                SELECT DeveloperName, Hostname__c, Active__c, Signing_Secret__c, Max_Attempts__c, Description__c
                FROM CAP_Webhook_Endpoint__mdt
            ]) {
                if (String.isNotBlank(row.Hostname__c)) {
                    cache.put(row.Hostname__c.toLowerCase(), row);
                }
            }
        } catch (Exception ignored) {
            // CMT read should never fail in practice; an empty cache is the
            // safe default (everything rejected).
        }
    }

    /**
     * @description Test seam — replace the cache with an arbitrary map so
     *              tests can simulate allowlist hits without inserting
     *              Custom Metadata rows (which can't be inserted from Apex
     *              in test context anyway). Production code never calls this.
     */
    @TestVisible
    private static void overrideCache(Map<String, CAP_Webhook_Endpoint__mdt> seed) {
        cache = seed == null ? new Map<String, CAP_Webhook_Endpoint__mdt>() : seed;
    }
}
