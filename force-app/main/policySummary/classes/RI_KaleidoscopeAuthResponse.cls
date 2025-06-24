/**
 * Class representing the structure of the Kaleidoscope authentication response.
 */
@SuppressWarnings('PMD.FieldNamingConventions, PMD.VariableNamingConventions')
public class RI_KaleidoscopeAuthResponse {
    public Integer status;
    public String message;
    public String timestamp;
    public Data data;

    public class Data {
        public String access_token;
        public String token_type;
    }
}
