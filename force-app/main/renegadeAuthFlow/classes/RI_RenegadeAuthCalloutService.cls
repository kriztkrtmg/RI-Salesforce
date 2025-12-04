@SuppressWarnings('PMD.VariableNamingConventions')
public class RI_RenegadeAuthCalloutService {
    static Integer retryCount = 0;
    static Integer maxRetries = Test.isRunningTest() ? 1 : 3;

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

    private class RenegadeAuthResponse {
        public String access_token;
        public Integer expires_in;
    }

    //Might not be the right place for this, a helper or utility would likely be best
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
