/**
 * @description Service class for VRNA Vehicle API calls
 * @author Sumee
 * @group Underwriting
 */
public with sharing class RI_VehicleAPIService {
    /**
     * @description Get vehicle years from VRNA API
     * @return List<Map<String, String>> List of year options with label and value
     */
    @AuraEnabled(cacheable=true)
    public static List<Map<String, String>> getVehicleYears() {
        return fetchVehicleData('/precis/impl/api/v1/vehicles/years', 'vehicle years');
    }

    /**
     * @description Get vehicle makes for a specific year from VRNA API
     * @param year The vehicle year
     * @return List<Map<String, String>> List of make options with label and value
     */
    @AuraEnabled(cacheable=true)
    public static List<Map<String, String>> getVehicleMakes(String year) {
        if (String.isBlank(year)) {
            return new List<Map<String, String>>();
        }

        String endpoint = '/precis/impl/api/v1/vehicles/makes?year=' + EncodingUtil.urlEncode(year, 'UTF-8');
        return fetchVehicleData(endpoint, 'vehicle makes');
    }

    /**
     * @description Get vehicle models for a specific year and make from VRNA API
     * @param year The vehicle year
     * @param make The vehicle make
     * @return List<Map<String, String>> List of model options with label and value
     */
    @AuraEnabled(cacheable=true)
    public static List<Map<String, String>> getVehicleModels(String year, String make) {
        if (String.isBlank(year) || String.isBlank(make)) {
            return new List<Map<String, String>>();
        }

        String endpoint =
            '/precis/impl/api/v1/vehicles/models?year=' +
            EncodingUtil.urlEncode(year, 'UTF-8') +
            '&make=' +
            EncodingUtil.urlEncode(make, 'UTF-8');
        return fetchVehicleData(endpoint, 'vehicle models');
    }

    /**
     * @description Get vehicle body types for a specific year, make, and model from VRNA API
     * @param year The vehicle year
     * @param make The vehicle make
     * @param model The vehicle model
     * @return List<Map<String, String>> List of body type options with label and value
     */
    @AuraEnabled(cacheable=true)
    public static List<Map<String, String>> getVehicleBodyTypes(String year, String make, String model) {
        if (String.isBlank(year) || String.isBlank(make) || String.isBlank(model)) {
            return new List<Map<String, String>>();
        }

        String endpoint =
            '/precis/impl/api/v1/vehicles/body-types?year=' +
            EncodingUtil.urlEncode(year, 'UTF-8') +
            '&make=' +
            EncodingUtil.urlEncode(make, 'UTF-8') +
            '&model=' +
            EncodingUtil.urlEncode(model, 'UTF-8');
        return fetchVehicleData(endpoint, 'vehicle body types');
    }

    /**
     * @description Common method to fetch vehicle data from VRNA API
     * @param endpoint The API endpoint path (without base URL)
     * @param operationName The name of the operation for error messages
     * @return List<Map<String, String>> List of options with label and value
     */
    @SuppressWarnings('PMD.ApexSuggestUsingNamedCred')
    private static List<Map<String, String>> fetchVehicleData(String endpoint, String operationName) {
        try {
            String baseUrl = getBaseUrl();
            String fullEndpoint = baseUrl + endpoint;

            HttpRequest request = new HttpRequest();
            request.setEndpoint(fullEndpoint);
            request.setMethod('GET');
            request.setHeader('Content-Type', 'application/json');
            // Using manual Authorization header as base URL comes from custom settings
            // Named credentials would require refactoring to use a static endpoint
            request.setHeader('Authorization', getToken());
            request.setTimeout(30000);

            Http http = new Http();
            HttpResponse response = http.send(request);

            if (response.getStatusCode() == 200) {
                Map<String, Object> responseMap = (Map<String, Object>) JSON.deserializeUntyped(response.getBody());
                List<Object> dataList = (List<Object>) responseMap.get('data');

                List<Map<String, String>> options = new List<Map<String, String>>();
                for (Object item : dataList) {
                    Map<String, Object> itemData = (Map<String, Object>) item;
                    options.add(
                        new Map<String, String>{
                            'label' => (String) itemData.get('name'),
                            'value' => (String) itemData.get('code')
                        }
                    );
                }

                return options;
            } else {
                throw new AuraHandledException('Failed to fetch ' + operationName + ': ' + response.getStatusCode());
            }
        } catch (Exception e) {
            throw new AuraHandledException('Error fetching ' + operationName + ': ' + e.getMessage());
        }
    }

    /**
     * @description Get the base URL from custom settings (public method for LWC)
     * @return String The base URL for VRNA API
     */
    @AuraEnabled(cacheable=true)
    public static String getVRNABaseURL() {
        return getBaseUrl();
    }

    /**
     * @description Get the base URL from custom settings
     * @return String The base URL for VRNA API
     */
    private static String getBaseUrl() {
        try {
            Renegade_Org_Settings__c settings = Renegade_Org_Settings__c.getOrgDefaults();
            if (settings != null && String.isNotBlank(settings.Renegade_Base_URL__c)) {
                return settings.Renegade_Base_URL__c;
            }
            // Fallback to QA URL if custom setting is not configured
            return 'https://qa.api.vrna.renegadeinsurance.com';
        } catch (Exception e) {
            // Error logged via Logger.error below
            // Fallback to QA URL
            return 'https://qa.api.vrna.renegadeinsurance.com';
        }
    }

    /**
     * @description Get the Bearer token for API authentication
     * @return String The Bearer token
     */
    private static String getToken() {
        return 'Bearer ' + RI_RenegadeAuthCalloutService.getTokenForLabel(System.Label.Renegade_Cache_Name);
    }
}
