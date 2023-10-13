/**
 * Name: RI_GoogleConnection
 * Description: This class will handle generating and posting requests for google apis.
 *              It should not care what data is going in or out, it only builds and sends
 *              requests.
 */
public class RI_GoogleConnection {
    static Renegade_Org_Settings__c settings = Renegade_Org_Settings__c.getOrgDefaults();
    static final String BASE_GOOGLE_MAP_URL = 'https://maps.googleapis.com/maps/api';
    static final String PLACES_TEXT_SEARCH_URL = '/place/textsearch/json?query={0}&fields=formatted_address,place_id&region=us&{1}';
    static final String PLACES_DETAIL_URL = '/place/details/json?place_id={0}&{1}&{2}';
    static final String FIELDS_PARAM = 'fields=formatted_address,address_component,geometry';
    
    public static String findPlaces(String searchTerm){
        List<Object> paramList = new List<Object>{ EncodingUtil.urlEncode(searchTerm, 'UTF-8'), getApiKey() };
        String fullUrl = BASE_GOOGLE_MAP_URL + String.format(PLACES_TEXT_SEARCH_URL, paramList);
        RI_HttpCalloutUtilityParams wrapper = new RI_HttpCalloutUtilityParams();
        wrapper.setUrlOrNamedCredential(fullUrl);
        wrapper.setHttpBodyTypeEnum( RI_HttpBodyTypeEnum.STRING_TYPE );
        return (String) RI_HttpCalloutUtility.doGet( wrapper );
    }

    public static String getPlaceDetails(String placeId){
        List<Object> paramList = new List<Object>{ placeId, FIELDS_PARAM, getApiKey() };
        String fullUrl = BASE_GOOGLE_MAP_URL + String.format(PLACES_DETAIL_URL, paramList);
        RI_HttpCalloutUtilityParams wrapper = new RI_HttpCalloutUtilityParams();
        wrapper.setUrlOrNamedCredential(fullUrl);
        wrapper.setHttpBodyTypeEnum( RI_HttpBodyTypeEnum.STRING_TYPE );
        return (String) RI_HttpCalloutUtility.doGet( wrapper );
    }

    static String getApiKey(){
        return 'key=' + EncodingUtil.base64Decode(settings.Google_Api_Key__c).toString();
    }
}