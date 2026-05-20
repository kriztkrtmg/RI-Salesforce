/**
 * Token data returned by Auth0 /oauth/token (client_credentials grant).
 */
public class RI_Auth0TokenDTO {
    public String accessToken;
    public Datetime expiresAt;
    public Integer expiresInSeconds;
}
