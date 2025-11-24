/**
 * @description       : Controller for Google Analytics with Measurement Protocol support.
 * @author            : Arijeet
 * @group             : Google Analytics
 * @last modified on  : 11-24-2025
 * @last modified by  : Arijeet
**/
public with sharing class RI_GoogleAnalyticsController {

    private static final String GA_ENDPOINT = 'https://www.google-analytics.com/mp/collect';
    private static final String GA_DEBUG_ENDPOINT = 'https://www.google-analytics.com/debug/mp/collect';

    /**
     * @description Inner class to hold page view data
     */
    public class PageViewData {
        @AuraEnabled public String pageTitle;
        @AuraEnabled public String pageLocation;
        @AuraEnabled public String pagePath;
        @AuraEnabled public String contentGroup;
        @AuraEnabled public Map<String, String> additionalParams;
    }

    /**
     * @description Retrieves the GA4 Measurement ID from the Google_Analytics__c hierarchy custom setting.
     * @return String GA Measurement ID or null if not configured.
     */
    @AuraEnabled(cacheable=true)
    public static String getMeasurementId() {
        Google_Analytics__c defaults = Google_Analytics__c.getOrgDefaults();
        if (defaults == null) {
            return null;
        }
        return defaults.MeasurementID__c;
    }

    /**
     * @description Fetches categorical metadata for a record (RecordType, Department, etc.)
     * @param recordId The record ID to fetch metadata for
     * @return Map<String, String> Map of metadata fields
     */
    private static Map<String, String> getRecordMetadata(String recordId) {
        Map<String, String> metadata = new Map<String, String>();

        if (String.isBlank(recordId)) {
            return metadata;
        }

        try {
            // Get object type from record ID
            Id recordIdObj = Id.valueOf(recordId);
            String objectType = recordIdObj.getSObjectType().getDescribe().getName();
            metadata.put('object_type', objectType);

            // Query RecordType.Name for all objects
            String query = 'SELECT RecordType.Name';

            // Add object-specific fields
            if (objectType == 'VRNA__Policy__c') {
                query += ', VRNA__Department__c';
            }

            query += ' FROM ' + objectType + ' WHERE Id = :recordId LIMIT 1';

            SObject record = Database.query(query);

            // Extract RecordType.Name
            if (record.getSObject('RecordType') != null) {
                String recordTypeName = (String) record.getSObject('RecordType').get('Name');
                if (String.isNotBlank(recordTypeName)) {
                    metadata.put('record_type', recordTypeName);
                }
            }

            // Extract Department (for Policies)
            if (objectType == 'VRNA__Policy__c' && record.get('VRNA__Department__c') != null) {
                String department = (String) record.get('VRNA__Department__c');
                if (String.isNotBlank(department)) {
                    metadata.put('department', department);
                }
            }

        } catch (Exception e) {
            Logger.error('@@GA Error fetching record metadata', e);
        }

        return metadata;
    }

    /**
     * @description Retrieves the GA4 API Secret from the Google_Analytics__c hierarchy custom setting.
     * @return String API Secret or null if not configured.
     */
    private static String getApiSecret() {
        Google_Analytics__c defaults = Google_Analytics__c.getOrgDefaults();
        if (defaults == null) {
            return null;
        }
        return defaults.API_Secret__c;
    }

    /**
     * @description Generates or retrieves a client ID for the current user.
     * @return String Client ID in GA4 format.
     */
    private static String getClientId() {
        // Use User ID as the base for consistency across sessions
        String userId = UserInfo.getUserId();
        // Remove hyphens and take first 10 chars + timestamp component
        String cleanId = userId.replace('-', '').substring(0, 10);
        Long timestamp = DateTime.now().getTime() / 1000;
        return cleanId + '.' + String.valueOf(timestamp);
    }

    /**
     * @description Sends an event to GA4 using Measurement Protocol.
     * @param eventName The name of the event (e.g., 'page_view', 'button_click')
     * @param eventParamsJson JSON string of event parameters
     * @param useDebug Whether to use debug endpoint (shows validation errors)
     *
     */
    @future(callout=true)
    public static void sendEventAsync(String eventName, String eventParamsJson, Boolean useDebug) {
        try {
            String measurementId = getMeasurementId();
            String apiSecret = getApiSecret();

            if (String.isBlank(measurementId) || String.isBlank(apiSecret)) {
                Logger.warn('GA4: Missing Measurement ID or API Secret in custom settings');
                return;
            }

            String clientId = getClientId();
            Map<String, Object> eventParams = (Map<String, Object>) JSON.deserializeUntyped(eventParamsJson);

            sendEvent(measurementId, apiSecret, clientId, eventName, eventParams, useDebug);

        } catch (Exception e) {
            Logger.error('GA4 Error: ' + e.getMessage(), e);
        }
    }

    /**
     * @description Internal method to send event via HTTP callout.
     * @param measurementId The GA4 Measurement ID
     * @param apiSecret The GA4 API Secret
     * @param clientId The GA4 Client ID
     * @param eventName The name of the event
     * @param eventParams Map of event parameters
     * @param useDebug Whether to use debug endpoint (shows validation errors)
     */
    @SuppressWarnings('PMD.ExcessiveParameterList')
    private static void sendEvent(String measurementId, String apiSecret, String clientId,
                                   String eventName, Map<String, Object> eventParams, Boolean useDebug) {
        try {
            String endpoint = (useDebug ? GA_DEBUG_ENDPOINT : GA_ENDPOINT) +
                            '?measurement_id=' + measurementId +
                            '&api_secret=' + apiSecret;

            // Build payload according to GA4 Measurement Protocol spec
            Map<String, Object> payload = new Map<String, Object>{
                'client_id' => clientId,
                'user_id' => UserInfo.getUserId(), // Optional: helps with cross-device tracking
                'events' => new List<Object>{
                    new Map<String, Object>{
                        'name' => eventName,
                        'params' => eventParams
                    }
                }
            };

            HttpRequest req = new HttpRequest();
            req.setEndpoint(endpoint);
            req.setMethod('POST');
            req.setHeader('Content-Type', 'application/json');
            req.setTimeout(10000);
            req.setBody(JSON.serialize(payload));

            Http http = new Http();
            HttpResponse res = http.send(req);

            if (useDebug) {
                Logger.debug('GA4 Debug Response [' + res.getStatusCode() + ']: ' + res.getBody());
            } else {
                Logger.info('GA4 Event Sent [' + res.getStatusCode() + ']: ' + eventName);
            }

            // Log if there are validation errors
            if (res.getStatusCode() != 204 && res.getStatusCode() != 200) {
                Logger.warn('GA4 Error Response: ' + res.getBody());
            }

        } catch (Exception e) {
            Logger.error('GA4 HTTP Error: ' + e.getMessage(), e);
        }
    }

    /**
     * @description Tracks a page view event with all metadata.
     * @param data PageViewData object containing all page view information
     */
    @AuraEnabled
    public static void trackPageView(PageViewData data) {
        Map<String, Object> params = new Map<String, Object>{
            'page_title' => data.pageTitle,
            'page_location' => data.pageLocation,
            'page_path' => data.pagePath,
            'engagement_time_msec' => 100 // Required for page_view events
        };

        // Add content group if provided
        if (String.isNotBlank(data.contentGroup)) {
            params.put('content_group', data.contentGroup);
        }

        // Check if recordId is in additionalParams and fetch metadata
        String recordId = (data.additionalParams != null) ? data.additionalParams.get('record_id') : null;
        Map<String, String> recordMetadata = getRecordMetadata(recordId);
        if (recordMetadata != null && !recordMetadata.isEmpty()) {
            params.putAll(recordMetadata);
        }

        // Merge additional parameters if provided
        if (data.additionalParams != null && !data.additionalParams.isEmpty()) {
            params.putAll(data.additionalParams);
        }

        String paramsJson = JSON.serialize(params);
        sendEventAsync('page_view', paramsJson, false);
    }

    /**
     * @description Tracks a custom event.
     * @param eventName The name of the event
     * @param eventParams Map of event parameters (will be serialized to JSON)
     */
    @AuraEnabled
    public static void trackEvent(String eventName, Map<String, Object> eventParams) {
        if (String.isBlank(eventName)) {
            throw new AuraHandledException('Event name is required');
        }

        if (eventParams == null) {
            eventParams = new Map<String, Object>();
        }

        String paramsJson = JSON.serialize(eventParams);
        sendEventAsync(eventName, paramsJson, false);
    }

    /**
     * @description Tracks a custom event with debug mode enabled.
     * Useful for testing - shows validation errors in debug logs.
     * @param eventName The name of the event
     * @param eventParams Map of event parameters
     */
    @AuraEnabled
    public static void trackEventDebug(String eventName, Map<String, Object> eventParams) {
        if (String.isBlank(eventName)) {
            throw new AuraHandledException('Event name is required');
        }

        if (eventParams == null) {
            eventParams = new Map<String, Object>();
        }

        String paramsJson = JSON.serialize(eventParams);
        sendEventAsync(eventName, paramsJson, true);
    }
}