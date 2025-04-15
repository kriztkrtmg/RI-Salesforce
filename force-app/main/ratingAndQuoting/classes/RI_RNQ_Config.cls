public class RI_RNQ_Config {
	public static final String CACHE_PARTITION = 'local.rnqPartition';
	public static final String TOKEN_CACHE_KEY = 'token';
	public static final String TOKEN_EXPIRY_CACHE_KEY = 'expires';

	public static final String AUTH_ENDPOINT = 'realms/master/protocol/openid-connect/token';
	public static final String TOKEN_VALIDATE_EXCEPTION = 'Token generation failed: Missing keys -> access_token or expires_in.';

	public static final String PHOENIX_LOB_URL = '/phoenix/api/v2/line-of-business/{0}/carriers';
	public static final String STATE_PARAMS = '?stateOrProvinceCode=';
	public static final List<String> INTEGRATION_TYPES = new List<String>{ 'EZLYNX', 'DIRECT' };

	public static final Map<String, String> POLICY_TYPE_LOB_MAPPING = new Map<String, String>{
		'Homeowners' => 'HOME',
		'Personal Auto' => 'AUTO',
		'Flood' => 'FLOOD'
	};
}
