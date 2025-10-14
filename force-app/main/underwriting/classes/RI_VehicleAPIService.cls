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
        try {
            String baseUrl = getBaseUrl();
            String endpoint = baseUrl + '/precis/impl/api/v1/vehicles/years';

            HttpRequest request = new HttpRequest();
            request.setEndpoint(endpoint);
            request.setMethod('GET');
            request.setHeader('Content-Type', 'application/json');
            request.setTimeout(30000);

            Http http = new Http();
            HttpResponse response = http.send(request);

            if (response.getStatusCode() == 200) {
                Map<String, Object> responseMap = (Map<String, Object>) JSON.deserializeUntyped(response.getBody());
                List<Object> dataList = (List<Object>) responseMap.get('data');

                List<Map<String, String>> yearOptions = new List<Map<String, String>>();
                for (Object item : dataList) {
                    Map<String, Object> yearData = (Map<String, Object>) item;
                    yearOptions.add(
                        new Map<String, String>{
                            'label' => (String) yearData.get('name'),
                            'value' => (String) yearData.get('code')
                        }
                    );
                }

                return yearOptions;
            } else {
                System.debug('Error fetching vehicle years: ' + response.getStatusCode() + ' - ' + response.getBody());
                throw new AuraHandledException('Failed to fetch vehicle years: ' + response.getStatusCode());
            }
        } catch (Exception e) {
            System.debug('Exception in getVehicleYears: ' + e.getMessage());
            Logger.error('Error fetching vehicle years: ' + e.getMessage(), e);
            Logger.saveLog();
            throw new AuraHandledException('Error fetching vehicle years: ' + e.getMessage());
        }
    }

    /**
     * @description Get vehicle makes for a specific year from VRNA API
     * @param year The vehicle year
     * @return List<Map<String, String>> List of make options with label and value
     */
    @AuraEnabled(cacheable=true)
    public static List<Map<String, String>> getVehicleMakes(String year) {
        try {
            if (String.isBlank(year)) {
                return new List<Map<String, String>>();
            }

            String baseUrl = getBaseUrl();
            String endpoint =
                baseUrl +
                '/precis/impl/api/v1/vehicles/makes?year=' +
                EncodingUtil.urlEncode(year, 'UTF-8');

            HttpRequest request = new HttpRequest();
            request.setEndpoint(endpoint);
            request.setMethod('GET');
            request.setHeader('Content-Type', 'application/json');
            request.setTimeout(30000);

            Http http = new Http();
            HttpResponse response = http.send(request);

            if (response.getStatusCode() == 200) {
                Map<String, Object> responseMap = (Map<String, Object>) JSON.deserializeUntyped(response.getBody());
                List<Object> dataList = (List<Object>) responseMap.get('data');

                List<Map<String, String>> makeOptions = new List<Map<String, String>>();
                for (Object item : dataList) {
                    Map<String, Object> makeData = (Map<String, Object>) item;
                    makeOptions.add(
                        new Map<String, String>{
                            'label' => (String) makeData.get('name'),
                            'value' => (String) makeData.get('code')
                        }
                    );
                }

                return makeOptions;
            } else {
                System.debug('Error fetching vehicle makes: ' + response.getStatusCode() + ' - ' + response.getBody());
                throw new AuraHandledException('Failed to fetch vehicle makes: ' + response.getStatusCode());
            }
        } catch (Exception e) {
            System.debug('Exception in getVehicleMakes: ' + e.getMessage());
            Logger.error('Error fetching vehicle makes: ' + e.getMessage(), e);
            Logger.saveLog();
            throw new AuraHandledException('Error fetching vehicle makes: ' + e.getMessage());
        }
    }

    /**
     * @description Get vehicle models for a specific year and make from VRNA API
     * @param year The vehicle year
     * @param make The vehicle make
     * @return List<Map<String, String>> List of model options with label and value
     */
    @AuraEnabled(cacheable=true)
    public static List<Map<String, String>> getVehicleModels(String year, String make) {
        try {
            if (String.isBlank(year) || String.isBlank(make)) {
                return new List<Map<String, String>>();
            }

            String baseUrl = getBaseUrl();
            String endpoint =
                baseUrl +
                '/precis/impl/api/v1/vehicles/models?year=' +
                EncodingUtil.urlEncode(year, 'UTF-8') +
                '&make=' +
                EncodingUtil.urlEncode(make, 'UTF-8');

            HttpRequest request = new HttpRequest();
            request.setEndpoint(endpoint);
            request.setMethod('GET');
            request.setHeader('Content-Type', 'application/json');
            request.setTimeout(30000);

            Http http = new Http();
            HttpResponse response = http.send(request);

            if (response.getStatusCode() == 200) {
                Map<String, Object> responseMap = (Map<String, Object>) JSON.deserializeUntyped(response.getBody());
                List<Object> dataList = (List<Object>) responseMap.get('data');

                List<Map<String, String>> modelOptions = new List<Map<String, String>>();
                for (Object item : dataList) {
                    Map<String, Object> modelData = (Map<String, Object>) item;
                    modelOptions.add(
                        new Map<String, String>{
                            'label' => (String) modelData.get('name'),
                            'value' => (String) modelData.get('code')
                        }
                    );
                }

                return modelOptions;
            } else {
                System.debug('Error fetching vehicle models: ' + response.getStatusCode() + ' - ' + response.getBody());
                throw new AuraHandledException('Failed to fetch vehicle models: ' + response.getStatusCode());
            }
        } catch (Exception e) {
            System.debug('Exception in getVehicleModels: ' + e.getMessage());
            Logger.error('Error fetching vehicle models: ' + e.getMessage(), e);
            Logger.saveLog();
            throw new AuraHandledException('Error fetching vehicle models: ' + e.getMessage());
        }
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
        try {
            if (String.isBlank(year) || String.isBlank(make) || String.isBlank(model)) {
                return new List<Map<String, String>>();
            }

            String baseUrl = getBaseUrl();
            String endpoint =
                baseUrl +
                '/precis/impl/api/v1/vehicles/body-types?year=' +
                EncodingUtil.urlEncode(year, 'UTF-8') +
                '&make=' +
                EncodingUtil.urlEncode(make, 'UTF-8') +
                '&model=' +
                EncodingUtil.urlEncode(model, 'UTF-8');

            HttpRequest request = new HttpRequest();
            request.setEndpoint(endpoint);
            request.setMethod('GET');
            request.setHeader('Content-Type', 'application/json');
            request.setTimeout(30000);

            Http http = new Http();
            HttpResponse response = http.send(request);

            if (response.getStatusCode() == 200) {
                Map<String, Object> responseMap = (Map<String, Object>) JSON.deserializeUntyped(response.getBody());
                List<Object> dataList = (List<Object>) responseMap.get('data');

                List<Map<String, String>> bodyTypeOptions = new List<Map<String, String>>();
                for (Object item : dataList) {
                    Map<String, Object> bodyTypeData = (Map<String, Object>) item;
                    bodyTypeOptions.add(
                        new Map<String, String>{
                            'label' => (String) bodyTypeData.get('name'),
                            'value' => (String) bodyTypeData.get('code')
                        }
                    );
                }

                return bodyTypeOptions;
            } else {
                System.debug(
                    'Error fetching vehicle body types: ' + response.getStatusCode() + ' - ' + response.getBody()
                );
                throw new AuraHandledException('Failed to fetch vehicle body types: ' + response.getStatusCode());
            }
        } catch (Exception e) {
            System.debug('Exception in getVehicleBodyTypes: ' + e.getMessage());
            Logger.error('Error fetching vehicle body types: ' + e.getMessage(), e);
            Logger.saveLog();
            throw new AuraHandledException('Error fetching vehicle body types: ' + e.getMessage());
        }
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
            System.debug('Error getting base URL: ' + e.getMessage());
            // Fallback to QA URL
            return 'https://qa.api.vrna.renegadeinsurance.com';
        }
    }
}
