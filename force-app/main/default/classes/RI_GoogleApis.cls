/**
 * Name: RI_GoogleApis
 * Description: This class is the `public` interface for our Google Apis.
 *              It should handle calling the connection class and then 
 *              parsing the response into useable objects.
 */
public class RI_GoogleApis {
    
    public static RI_GoogleApiResponseClasses.GooglePlacesResponse findPlacesForTerm(String searchTerm){
        String apiResponse = RI_GoogleConnection.findPlaces(searchTerm.trim());
        return ( RI_GoogleApiResponseClasses.GooglePlacesResponse ) JSON.deserialize(
            apiResponse, 
            RI_GoogleApiResponseClasses.GooglePlacesResponse.class
        );
    }

    public static RI_GoogleApiResponseClasses.GoogleDetailsResponse getDetailsForPlace(String placeId){
        String apiResponse = RI_GoogleConnection.getPlaceDetails(placeId);
        return ( RI_GoogleApiResponseClasses.GoogleDetailsResponse ) JSON.deserialize(
            apiResponse,
            RI_GoogleApiResponseClasses.GoogleDetailsResponse.class
        );
    }
}