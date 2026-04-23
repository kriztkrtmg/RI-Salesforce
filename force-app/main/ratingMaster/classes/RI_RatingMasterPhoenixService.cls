/**
 * External API layer for Phoenix service calls.
 * Handles carrier retrieval and integration type filtering.
 * Prism service calls will be added here as a separate class later.
 */
public with sharing class RI_RatingMasterPhoenixService {
    private static final String CARRIERS_ENDPOINT = '/phoenix/api/v2/line-of-business/{0}/carriers';
    private static final String STATE_PARAM = '?stateOrProvinceCode=';
    // Flood carriers are DIRECT-integrated, not EZLYNX, so DIRECT is opened up for FLOOD only.
    // Every other LOB keeps EZLYNX-only filtering.
    private static final String FLOOD_LOB = 'FLOOD';
    private static final Set<String> BASE_INTEGRATION_TYPES = new Set<String>{ 'EZLYNX' };
    private static final Set<String> FLOOD_INTEGRATION_TYPES = new Set<String>{ 'EZLYNX', 'DIRECT' };

    /**
     * Fetches available carriers from Phoenix API for a given LOB and state.
     * Filters results to the integration types supported for that LOB:
     *   - FLOOD: EZLYNX + DIRECT (Flood carriers ship as DIRECT)
     *   - everything else: EZLYNX only
     *
     * @param lobCode Phoenix LOB code (HOME, AUTO, FLOOD, etc.)
     * @param stateCode US state ISO code (GA, FL, TX, etc.)
     * @return List of PhoenixCarrier with only supported integration types
     */
    public static List<RI_RatingMasterDTO.PhoenixCarrier> getCarriers(String lobCode, String stateCode) {
        String endpoint = buildCarriersEndpoint(lobCode, stateCode);
        System.debug('[Phoenix] GET ' + endpoint);

        String responseBody = doGet(endpoint);
        System.debug('[Phoenix] Response received, length: ' + responseBody.length());

        List<RI_RatingMasterDTO.PhoenixCarrier> allCarriers = (List<RI_RatingMasterDTO.PhoenixCarrier>) JSON.deserialize(
            responseBody,
            List<RI_RatingMasterDTO.PhoenixCarrier>.class
        );
        System.debug('[Phoenix] Deserialized ' + allCarriers.size() + ' total carriers from response');

        Set<String> allowedTypes = getAllowedIntegrationTypes(lobCode);
        List<RI_RatingMasterDTO.PhoenixCarrier> filtered = filterBySupportedIntegrationType(allCarriers, allowedTypes);
        System.debug(
            '[Phoenix] After integration filter (' +
                String.join(new List<String>(allowedTypes), '/') +
                ') for LOB ' +
                lobCode +
                ': ' +
                filtered.size() +
                ' carriers'
        );

        return filtered;
    }

    /**
     * Extracts the set of carrier codes from a Phoenix response.
     */
    public static Set<String> extractCarrierCodes(List<RI_RatingMasterDTO.PhoenixCarrier> carriers) {
        Set<String> codes = new Set<String>();
        for (RI_RatingMasterDTO.PhoenixCarrier carrier : carriers) {
            if (String.isNotBlank(carrier.carrierCode)) {
                codes.add(carrier.carrierCode);
            }
        }
        return codes;
    }

    // ── Private Helpers ──

    private static String buildCarriersEndpoint(String lobCode, String stateCode) {
        Renegade_Org_Settings__c settings = Renegade_Org_Settings__c.getOrgDefaults();
        String baseUrl = settings.Renegade_Base_URL__c;
        String path = String.format(CARRIERS_ENDPOINT, new List<String>{ lobCode });
        String url = baseUrl + path;

        if (String.isNotBlank(stateCode)) {
            url += STATE_PARAM + stateCode;
        }
        return url;
    }

    private static String doGet(String endpoint) {
        HttpRequest req = new HttpRequest();
        req.setEndpoint(endpoint);
        req.setMethod('GET');
        req.setTimeout(30000);
        req.setHeader('Content-Type', 'application/json');
        req.setHeader('Accept', '*/*');
        req.setHeader('Authorization', 'Bearer ' + getAuthToken());

        Http http = new Http();
        HttpResponse res = http.send(req);

        if (res.getStatusCode() != 200) {
            throw new CalloutException('Phoenix API error: ' + res.getStatusCode() + ' - ' + res.getBody());
        }
        return res.getBody();
    }

    private static String getAuthToken() {
        return RI_RenegadeAuthCalloutService.getTokenForLabel(System.Label.Renegade_Cache_Name);
    }

    private static Set<String> getAllowedIntegrationTypes(String lobCode) {
        return FLOOD_LOB.equalsIgnoreCase(lobCode) ? FLOOD_INTEGRATION_TYPES : BASE_INTEGRATION_TYPES;
    }

    private static List<RI_RatingMasterDTO.PhoenixCarrier> filterBySupportedIntegrationType(
        List<RI_RatingMasterDTO.PhoenixCarrier> carriers,
        Set<String> allowedTypes
    ) {
        List<RI_RatingMasterDTO.PhoenixCarrier> filtered = new List<RI_RatingMasterDTO.PhoenixCarrier>();
        for (RI_RatingMasterDTO.PhoenixCarrier carrier : carriers) {
            if (hasSupportedIntegrationType(carrier, allowedTypes)) {
                filtered.add(carrier);
            }
        }
        return filtered;
    }

    private static Boolean hasSupportedIntegrationType(
        RI_RatingMasterDTO.PhoenixCarrier carrier,
        Set<String> allowedTypes
    ) {
        if (carrier.jurisdictions == null) {
            return false;
        }
        for (RI_RatingMasterDTO.PhoenixJurisdiction jurisdiction : carrier.jurisdictions) {
            if (allowedTypes.contains(jurisdiction.integrationType)) {
                return true;
            }
        }
        return false;
    }
}