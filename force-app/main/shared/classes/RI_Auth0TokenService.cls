/**
 * Auth0 access-token service for all Renegade outbound services that need a
 * Bearer token (prism-next, future Phoenix/Athena/etc.).
 *
 * Cache strategy: Cache.Org (Platform Cache, partition "auth0Tokens").
 *   - No DML, no enqueueJob — purely synchronous reads/writes.
 *   - This matters because Salesforce blocks callouts after any DML or async
 *     job submission in the same transaction ("uncommitted work pending").
 *     The whole point of this service is to be safely callable right before
 *     the caller makes its own callout to the downstream API.
 *   - Cache TTL = (token expires_in) - EXPIRY_BUFFER_SECONDS, so a cache hit
 *     always returns a token with at least the buffer remaining.
 *
 * 401 handling: callers retry once via getTokenForceRefresh after a 401 from
 * the downstream service. See RI_RMPrismCalloutHelper for the canonical pattern.
 *
 * Driven by the Service_API_Setting__mdt CMT — adding a new service is a CMT
 * row plus an EC/NC pair, no Apex change here.
 */
public without sharing class RI_Auth0TokenService {
    @TestVisible
    private static final Integer EXPIRY_BUFFER_SECONDS = 60;
    @TestVisible
    private static final String CACHE_PARTITION = 'local.auth0Tokens';

    /**
     * Test-only mock store. When a test registers a token via setMockToken,
     * getToken/getTokenForceRefresh return it directly and skip the cache /
     * Service_API_Setting__mdt lookup / Auth0 mint callout entirely. This
     * matches the runtime-mock pattern used by RI_BrizaHelper.getBrizaCarrierMappers.
     */
    @TestVisible
    private static Map<String, String> mockTokensByServiceKey = new Map<String, String>();

    @TestVisible
    private static void setMockToken(String serviceKey, String token) {
        if (String.isNotBlank(serviceKey)) {
            mockTokensByServiceKey.put(serviceKey, token);
        }
    }

    @TestVisible
    private static void clearMockTokens() {
        mockTokensByServiceKey.clear();
    }

    public static String getToken(String serviceKey) {
        if (String.isBlank(serviceKey)) {
            throw new RI_Auth0Exception('serviceKey is required');
        }
        if (Test.isRunningTest() && mockTokensByServiceKey.containsKey(serviceKey)) {
            return mockTokensByServiceKey.get(serviceKey);
        }
        String cached = readCache(serviceKey);
        if (String.isNotBlank(cached)) {
            return cached;
        }
        return mintAndCache(serviceKey);
    }

    public static String getTokenForceRefresh(String serviceKey) {
        if (String.isBlank(serviceKey)) {
            throw new RI_Auth0Exception('serviceKey is required');
        }
        if (Test.isRunningTest() && mockTokensByServiceKey.containsKey(serviceKey)) {
            return mockTokensByServiceKey.get(serviceKey);
        }
        return mintAndCache(serviceKey);
    }

    public static void invalidate(String serviceKey) {
        if (String.isBlank(serviceKey)) {
            return;
        }
        try {
            Cache.OrgPartition partition = Cache.Org.getPartition(CACHE_PARTITION);
            String cacheKey = toCacheKey(serviceKey);
            if (partition != null && partition.contains(cacheKey)) {
                partition.remove(cacheKey);
            }
        } catch (Exception e) {
            Logger.warn('RI_Auth0TokenService.invalidate failed for ' + serviceKey + ': ' + e.getMessage());
        }
    }

    private static String mintAndCache(String serviceKey) {
        Service_API_Setting__mdt cfg = Service_API_Setting__mdt.getInstance(serviceKey);
        if (cfg == null) {
            throw new RI_Auth0Exception(
                'No Service_API_Setting__mdt record found for serviceKey "' + serviceKey + '"'
            );
        }
        RI_Auth0TokenDTO minted = RI_Auth0MintHelper.mint(cfg);
        writeCache(serviceKey, minted);
        return minted.accessToken;
    }

    private static String readCache(String serviceKey) {
        try {
            Cache.OrgPartition partition = Cache.Org.getPartition(CACHE_PARTITION);
            if (partition == null) {
                return null;
            }
            Object cached = partition.get(toCacheKey(serviceKey));
            return cached == null ? null : (String) cached;
        } catch (Exception e) {
            Logger.warn('RI_Auth0TokenService.readCache failed for ' + serviceKey + ': ' + e.getMessage());
            return null;
        }
    }

    private static void writeCache(String serviceKey, RI_Auth0TokenDTO minted) {
        try {
            Cache.OrgPartition partition = Cache.Org.getPartition(CACHE_PARTITION);
            if (partition == null) {
                return;
            }
            // Cache.Org TTL must be between 300 and 86400 seconds (5 min – 24 hr).
            // Auth0 client_credentials tokens typically expire in 30 days, so we'll
            // almost always cap at 86400. The 300 floor is a safety net for unusual
            // token lifetimes (or test fixtures).
            Integer ttl = Math.max(300, minted.expiresInSeconds - EXPIRY_BUFFER_SECONDS);
            ttl = Math.min(ttl, 86400);
            partition.put(toCacheKey(serviceKey), minted.accessToken, ttl);
        } catch (Exception e) {
            Logger.warn('RI_Auth0TokenService.writeCache failed for ' + serviceKey + ': ' + e.getMessage());
        }
    }

    /**
     * Cache.Org keys must be strictly alphanumeric — underscores and other
     * separators are rejected. Strip them so service keys like "Prism_Next"
     * become valid cache keys ("PrismNext").
     */
    @TestVisible
    private static String toCacheKey(String serviceKey) {
        return serviceKey == null ? null : serviceKey.replaceAll('[^a-zA-Z0-9]', '');
    }
}
