/**
 * Name: GoogleApis
 * Description: This class is the `public` interface for our Google Apis.
 *              It should handle calling the connection class and then 
 *              parsing the response into useable objects.
 */
public class GoogleApis {
    
    public static GoogleApiResponseClasses.GooglePlacesResponse findPlacesForTerm(String searchTerm){
        String apiResponse = GoogleConnection.findPlaces(searchTerm.trim());
        return ( GoogleApiResponseClasses.GooglePlacesResponse ) JSON.deserialize(
            apiResponse, 
            GoogleApiResponseClasses.GooglePlacesResponse.class
        );
    }

    public static GoogleApiResponseClasses.GoogleDetailsResponse getDetailsForPlace(String placeId){
        String apiResponse = GoogleConnection.getPlaceDetails(placeId);
        return ( GoogleApiResponseClasses.GoogleDetailsResponse ) JSON.deserialize(
            apiResponse,
            GoogleApiResponseClasses.GoogleDetailsResponse.class
        );
    }
}