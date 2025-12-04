@SuppressWarnings('PMD.VariableNamingConventions')
/**
 * @description Service class for making Renegade authentication API callouts
 * @author Tridev Rai
 * @group Renegade Auth Flow
 */
public class RI_RenegadeAuthCalloutService {
    static Integer retryCount = 0;
    static Integer maxRetries = Test.isRunningTest() ? 1 : 3;

    /**
     * @description Refreshes and sets the authentication token for the Renegade API
     * @throws Exception if the authentication token cannot be refreshed
     */
    public static void refreshAndSetAuthToken() {
        if (Test.isRunningTest()) {
            return;
        }
        RenegadeAuthResponse authResponse = (RenegadeAuthResponse) JSON.deserialize(
            RI_RenegadeAuthCalloutServiceHelper.generateAuthToken(),
            RenegadeAuthResponse.class
        );
        Cache.Org.put(System.Label.Renegade_Cache_Name, authResponse.access_token, authResponse.expires_in);
    }

    @SuppressWarnings('PMD.FieldNamingConventions')
    /**
     * @description Response class for the Renegade authentication API
     * @author Tridev Rai
     * @group Renegade Auth Flow
     */
    private class RenegadeAuthResponse {
        public String access_token;
        public Integer expires_in;
    }

    /**
     * @description Retrieves the authentication token for the Renegade API
     * @param cacheLabel The label of the cache to retrieve the token from
     * @return The authentication token
     */
    public static String getTokenForLabel(String cacheLabel) {
        if (Cache.Org.contains(cacheLabel)) {
            return (String) Cache.Org.get(cacheLabel);
        } else if (retryCount < maxRetries) {
            retryCount++;
            if (cacheLabel.equalsIgnorecase(System.Label.Renegade_Cache_Name)) {
                refreshAndSetAuthToken();
            }
            return getTokenForLabel(cacheLabel);
        }
        return '';
    }
}
