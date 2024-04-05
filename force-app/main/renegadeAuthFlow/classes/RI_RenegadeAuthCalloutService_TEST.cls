@SuppressWarnings('PMD.ApexUnitTestClassShouldHaveAsserts,PMD.MethodNamingConventions')
@isTest
public class RI_RenegadeAuthCalloutService_TEST {
	@TestVisible
	static final String FAKE_TOKEN = 'THIS_IS_THE_FAKE_TOKEN';
	@TestVisible
	static final String AUTH_RESPONSE_BODY = '{"access_token":"' + FAKE_TOKEN + '", "expires_in":36000}';

	@TestVisible
	static HttpResponse getAuthResponseMock() {
		HttpResponse authRes = new HttpResponse();
		authRes.setStatusCode(200);
		authRes.setBody(AUTH_RESPONSE_BODY);
		return authRes;
	}

	@TestVisible
	static HttpResponse getAuthResponseMock(String responseBody) {
		HttpResponse authRes = new HttpResponse();
		authRes.setStatusCode(200);
		authRes.setBody(responseBody);
		return authRes;
	}

	/**
	 * Note: There is no 100% way of testing cached values. Need to revisit this in the future if issues arise.
	 */
	@isTest
	static void refreshAndSetAuthToken_Test() {
		Test.startTest();
		{
			Test.setMock(HttpCalloutMock.class, new RI_RenegadeCalloutServiceMockImpl(AUTH_RESPONSE_BODY, 200));
			RI_RenegadeAuthCalloutService.refreshAndSetAuthToken();
		}
		Test.stopTest();
	}

	@isTest
	static void getTokenForRenegadeAuth_Test() {
		String authTokenResult = '';
		Test.startTest();
		{
			Test.setMock(HttpCalloutMock.class, new RI_RenegadeCalloutServiceMockImpl(AUTH_RESPONSE_BODY, 200));
			authTokenResult = RI_RenegadeAuthCalloutService.getTokenForLabel(System.Label.Renegade_Cache_Name);
		}
	}
}
