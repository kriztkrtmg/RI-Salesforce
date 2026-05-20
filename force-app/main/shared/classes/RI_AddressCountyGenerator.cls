/**
 * RI_AddressCountyGenerator
 *
 * Synchronous, self-contained county lookup. Given a US address, queries Google Places
 * (text search + place details) and returns the county name with the trailing "County"
 * stripped. Returns null on blank input, no match, missing administrative_area_level_2,
 * or any exception (logged via Logger).
 *
 * Self-contained by design: does not call RI_GoogleApis, RI_GoogleConnection,
 * RI_GoogleApiResponseClasses, RI_AddressHelpers, or RI_HttpCalloutUtility. Those
 * classes are reference only.
 */
public with sharing class RI_AddressCountyGenerator {

    private static final String BASE_URL = 'https://maps.googleapis.com/maps/api';
    private static final String TEXT_SEARCH_PATH = '/place/textsearch/json';
    private static final String DETAILS_PATH = '/place/details/json';
    private static final String COUNTY_TYPE = 'administrative_area_level_2';
    private static final Integer CALLOUT_TIMEOUT_MS = 30000;

    @AuraEnabled
    public static String getCountyForAddress(String street, String city, String stateCode, String postalCode) {
        if (String.isBlank(street) || String.isBlank(city) || String.isBlank(stateCode) || String.isBlank(postalCode)) {
            return null;
        }

        try {
            String apiKey = resolveApiKey();
            if (String.isBlank(apiKey)) {
                return null;
            }

            String placeId = findFirstPlaceId(street, city, stateCode, postalCode, apiKey);
            if (String.isBlank(placeId)) {
                return null;
            }

            return extractCounty(placeId, apiKey);
        } catch (Exception ex) {
            Logger.error(ex.getMessage(), ex);
            Logger.saveLog();
            return null;
        }
    }

    private static String resolveApiKey() {
        Renegade_Org_Settings__c settings = Renegade_Org_Settings__c.getOrgDefaults();
        if (settings == null || String.isBlank(settings.Google_Api_Key__c)) {
            return null;
        }
        return EncodingUtil.base64Decode(settings.Google_Api_Key__c).toString();
    }

    private static String findFirstPlaceId(String street, String city, String stateCode, String postalCode, String apiKey) {
        String query = street + ', ' + city + ', ' + stateCode + ' ' + postalCode;
        String url = BASE_URL + TEXT_SEARCH_PATH
            + '?query=' + EncodingUtil.urlEncode(query, 'UTF-8')
            + '&region=us'
            + '&key=' + EncodingUtil.urlEncode(apiKey, 'UTF-8');

        String body = sendGet(url);
        if (String.isBlank(body)) {
            return null;
        }

        PlacesSearchResponse parsed = (PlacesSearchResponse) JSON.deserialize(body, PlacesSearchResponse.class);
        if (parsed == null || parsed.results == null || parsed.results.isEmpty()) {
            return null;
        }
        return parsed.results[0].place_id;
    }

    private static String extractCounty(String placeId, String apiKey) {
        String url = BASE_URL + DETAILS_PATH
            + '?place_id=' + EncodingUtil.urlEncode(placeId, 'UTF-8')
            + '&fields=address_components'
            + '&key=' + EncodingUtil.urlEncode(apiKey, 'UTF-8');

        String body = sendGet(url);
        if (String.isBlank(body)) {
            return null;
        }

        PlaceDetailsResponse parsed = (PlaceDetailsResponse) JSON.deserialize(body, PlaceDetailsResponse.class);
        if (parsed == null || parsed.result == null || parsed.result.address_components == null) {
            return null;
        }

        for (AddressComponent comp : parsed.result.address_components) {
            if (comp.types != null && comp.types.contains(COUNTY_TYPE) && String.isNotBlank(comp.long_name)) {
                return comp.long_name.replace('County', '').trim();
            }
        }
        return null;
    }

    private static String sendGet(String url) {
        HttpRequest req = new HttpRequest();
        req.setEndpoint(url);
        req.setMethod('GET');
        req.setTimeout(CALLOUT_TIMEOUT_MS);

        HttpResponse res = new Http().send(req);
        if (res.getStatusCode() != 200) {
            return null;
        }
        return res.getBody();
    }

    public class PlacesSearchResponse {
        public String status;
        public List<PlaceCandidate> results;
    }

    public class PlaceCandidate {
        public String place_id;
        public String formatted_address;
    }

    public class PlaceDetailsResponse {
        public String status;
        public DetailsResult result;
    }

    public class DetailsResult {
        public List<AddressComponent> address_components;
    }

    public class AddressComponent {
        public String long_name;
        public String short_name;
        public List<String> types;
    }
}
