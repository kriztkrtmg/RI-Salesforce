/**
 * @description       : Data Model for VDoc Token Response
 * @author            : ArijeetC
 * @group             : 
 * @last modified on  : 07-17-2024
**/
@SuppressWarnings('PMD.ExcessiveParameterList, PMD.VariableNamingConventions, PMD.PropertyNamingConventions')
public without sharing class RI_VDocAuthTokenResponse extends RI_VDocApiResponse {
    public String access_token { get; set; }
    public String token_type { get; set; }
    public String expires_in { get; set; }
    public String refresh_token { get; set; }

    public RI_VDocAuthTokenResponse ( String message, Integer statusCode) {
        super(message, statusCode);
    }

    public RI_VDocAuthTokenResponse(String accessToken, String tokenType, String expiresIn, String refreshToken, String message, Integer statusCode) {
        super(message, statusCode);
        this.access_token = accessToken;
        this.token_type = tokenType;
        this.expires_in = expiresIn;
        this.refresh_token = refreshToken;
    }
}
