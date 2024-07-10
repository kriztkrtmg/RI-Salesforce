/**
 * @description       : Data Model for VDoc Token Response
 * @author            : ArijeetC
 * @group             : 
 * @last modified on  : 07-10-2024
**/
@SuppressWarnings('PMD.ExcessiveParameterList')
public without sharing class RI_VDocAuthTokenResponse extends RI_VDocApiResponse {
    public String accessToken { get; set; }
    public String tokenType { get; set; }
    public String expiresIn { get; set; }
    public String refreshToken { get; set; }

    public RI_VDocAuthTokenResponse ( String message, Integer statusCode) {
        super(message, statusCode);
    }

    public RI_VDocAuthTokenResponse(String accessToken, String tokenType, String expiresIn, String refreshToken, String message, Integer statusCode) {
        super(message, statusCode);
        this.accessToken = accessToken;
        this.tokenType = tokenType;
        this.expiresIn = expiresIn;
        this.refreshToken = refreshToken;
    }
}
