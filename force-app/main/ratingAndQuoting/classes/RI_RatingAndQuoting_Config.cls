public class RI_RatingAndQuoting_Config {
	public static final String CACHE_PARTITION = 'local.rnqPartition';
	public static final String TOKEN_CACHE_KEY = 'token';
	public static final String TOKEN_EXPIRY_CACHE_KEY = 'expires';

	public static final String AUTH_ENDPOINT = 'realms/master/protocol/openid-connect/token';
    public static final String TOKEN_VALIDATE_EXCEPTION = 'Token generation failed: Missing keys -> access_token or expires_in.';
}