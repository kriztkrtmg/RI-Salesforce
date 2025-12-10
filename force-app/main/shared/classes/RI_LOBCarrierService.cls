/**
 * @description Service class for retrieving line of business carrier information
 * @author Tridev Rai
 * @group Shared
 */
public with sharing class RI_LOBCarrierService {
    public static final String LOB_CODE_HOME = 'HOME';
    public static final String LOB_CODE_AUTO = 'AUTO';
    public static final String LOB_CODE_FLOOD = 'FLOOD';
    public static final String STATE_PARAMS = '?stateOrProvinceCode=';
    public static final String INTEGRATION_TYPE_PARAMS = '&integrationType=';
    public static final String BASE_URL = '/phoenix/api/v2/line-of-business/{0}/carriers';
    public static final String BASE_URL_ALL_CARRIERS = '/phoenix/api/v2/line-of-business/carriers';
    public static final String BASE_URL_TOGGLE_CARRIERS = '/phoenix/api/v2/admin/line-of-business/{0}/carriers/{1}?enable={2}';
    public static final String BASE_URL_UPDATE_JURISDICTION = '/phoenix/api/v2/admin/line-of-business/{0}/carriers/{1}/update-jurisdiction';
    static Renegade_Org_Settings__c settings = Renegade_Org_Settings__c.getOrgDefaults();

    public static final Set<String> LOB_CODES = new Set<String>{ LOB_CODE_AUTO, LOB_CODE_HOME, LOB_CODE_FLOOD };

    /**
     * @description Retrieves LOB carriers organized by carrier code
     * @param lineOfBusinessCode The line of business code (HOME, AUTO, or FLOOD)
     * @return Map<String, RI_LOBCarrier> Map of carrier codes to LOB carrier objects
     */
    public static Map<String, RI_LOBCarrier> getLOBCarriersByCarrierCode(String lineOfBusinessCode) {
        Map<String, RI_LOBCarrier> lobCarriersByCarrierCodes = new Map<String, RI_LOBCarrier>();
        List<RI_LOBCarrier> responseCarriers = getLOBCarriers(lineOfBusinessCode, null, null);

        for (RI_LOBCarrier lobCarrier : responseCarriers) {
            lobCarriersByCarrierCodes.put(lobCarrier.carrierCode, lobCarrier);
        }

        return lobCarriersByCarrierCodes;
    }

    /**
     * @description Retrieves a list of LOB carriers based on line of business, state, and integration type
     * @param lineOfBusinessCode The line of business code (HOME, AUTO, or FLOOD)
     * @param state Optional state code filter
     * @param integrationType Optional integration type filter
     * @return List<RI_LOBCarrier> List of LOB carrier objects
     */
    public static List<RI_LOBCarrier> getLOBCarriers(String lineOfBusinessCode, String state, String integrationType) {
        if (!LOB_CODES.contains(lineOfBusinessCode)) {
            throw new LOBCarrierServiceException('LOB Code not found');
        }

        String carriersEndpoint =
            settings.Renegade_Base_URL__c + String.format(BASE_URL, new List<Object>{ lineOfBusinessCode });
        if (String.isNotBlank(state)) {
            carriersEndpoint += STATE_PARAMS + state;
        }
        if (String.isNotBlank(integrationType)) {
            carriersEndpoint += INTEGRATION_TYPE_PARAMS + integrationType;
        }

        String response = performGetRequest(carriersEndpoint);
        List<RI_LOBCarrier> responseCarriers = (List<RI_LOBCarrier>) JSON.deserialize(
            response,
            List<RI_LOBCarrier>.class
        );

        return responseCarriers;
    }

    /**
     * @description Retrieves carriers filtered by state, LOB type, and integration type
     * @param lobType The line of business type
     * @param state The state code
     * @param integrationType The integration type
     * @return List<RI_LOBCarrier> List of filtered LOB carrier objects
     */
    public static List<RI_LOBCarrier> getCarriersByStateLobTypeAndIntegrationType(
        String lobType,
        String state,
        String integrationType
    ) {
        return getLOBCarriers(lobType, state, integrationType);
    }

    /**
     * @description Retrieves carriers filtered by state and LOB type
     * @param state The state code
     * @param lobType The line of business type
     * @return List<RI_LOBCarrier> List of filtered LOB carrier objects
     */
    public static List<RI_LOBCarrier> getCarriersByStateAndlobType(String state, String lobType) {
        return getLOBCarriers(lobType, state, null);
    }

    /**
     * @description Retrieves all carriers across all lines of business
     * @return List<RI_LOBCarrier> List of all LOB carrier objects
     */
    public static List<RI_LOBCarrier> getAllCarriers() {
        String allCarrierEndpoint = settings.Renegade_Base_URL__c + BASE_URL_ALL_CARRIERS;
        String response = performGetRequest(allCarrierEndpoint);
        List<RI_LOBCarrier> responseCarriers = (List<RI_LOBCarrier>) JSON.deserialize(
            response,
            List<RI_LOBCarrier>.class
        );
        return responseCarriers;
    }

    /**
     * @description Returns the Bearer token for Renegade API authentication
     * @return The Bearer token string
     */
    static String getToken() {
        return 'Bearer ' + RI_RenegadeAuthCalloutService.getTokenForLabel(System.Label.Renegade_Cache_Name);
    }

    /**
     * @description Performs a GET request to retrieve carrier information from the Renegade API
     * @param carriersEndpoint The endpoint URL for the request
     * @return String The response from the API
     */
    private static String performGetRequest(String carriersEndpoint) {
        RI_HttpCalloutUtilityParams params = new RI_HttpCalloutUtilityParams();
        params.setUrlOrNamedCredential(carriersEndpoint);
        params.setHeaderMap(
            new Map<String, Object>{
                'Content-Type' => 'application/json',
                'Accept' => '*/*',
                'Authorization' => getToken()
            }
        );
        params.setHttpBodyTypeEnum(RI_HttpBodyTypeEnum.STRING_TYPE);
        String response = (String) RI_HttpCalloutUtility.doGet(params);
        return response;
    }

    /**
     * @description Custom exception class for LOB carrier service errors
     */
    public class LOBCarrierServiceException extends Exception {
    }
}
