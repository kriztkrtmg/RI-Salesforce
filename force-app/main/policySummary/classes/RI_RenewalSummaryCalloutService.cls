/**
 * Service class responsible for making callouts to the Kaleidoscope API
 * to submit policy summary data and handle the structured response.
 */
@SuppressWarnings('PMD.ApexSuggestUsingNamedCred')
public with sharing class RI_RenewalSummaryCalloutService {
	/**
	 * Sends summary request for each policy and parses the response to extract useful information.
	 *
	 * @param summaryRequestBodies Map of policy Ids to their structured data (as JSON).
	 */
	public static final String COMPARE_URI = 'api/v1/docuparser/policydifferences';
	public static final String ERROR_MESSAGE = 'Token could not be generated';

	public static RI_KaleidoscopeSummaryResponse.Data callOut(String requestBody) {
		Logger.info('Renewal Summary Request Bodies: ' + requestBody);
		String token;
		RI_Kaleidoscope_Creds__c settings;
		try {
			settings = RI_Kaleidoscope_Creds__c.getOrgDefaults();
			if (
				settings == null ||
				String.isBlank(settings.username__c) ||
				String.isBlank(settings.password__c) ||
				String.isBlank(settings.url__c)
			) {
				Logger.error(
					'Missing credentials in RI_Kaleidoscope_Creds__c. username__c=' +
						settings?.username__c +
						', password__c=' +
						settings?.password__c
				);
				throw new AuraHandledException(ERROR_MESSAGE);
			}
			token = RI_KaleidoscopeHTTPService.getToken(settings);
			if (token == null) {
				return null;
			}
		} catch (Exception e) {
			Logger.error('Failed to retrieve Kaleidoscope token: ' + e.getMessage());
			return null;
		}

		Http http = new Http();

		HttpRequest req = new HttpRequest();
		req.setEndpoint(settings.url__c + COMPARE_URI);
		req.setMethod('POST');
		req.setHeader('Content-Type', 'application/json');
		req.setHeader('Authorization', 'Bearer ' + token);
		req.setTimeout(120000);
		req.setBody(requestBody);

		try {
			HTTPResponse res = http.send(req);
			Logger.info('API Response for policy: ' + res.getBody());

			RI_KaleidoscopeSummaryResponse parsedResponse = (RI_KaleidoscopeSummaryResponse) JSON.deserialize(
				res.getBody(),
				RI_KaleidoscopeSummaryResponse.class
			);

			if (parsedResponse != null && parsedResponse.data != null) {
				String comparisonId = parsedResponse.data.comparison_id;
				String comparisonResult = parsedResponse.data.comparison_result;
				// Store or log the summary information
				Logger.info('Comparison ID: ' + comparisonId);
				Logger.info('Comparison Result: ' + comparisonResult);
				return parsedResponse.data;
			} else {
				Logger.warn('Parsed response missing result');
			}
		} catch (Exception ex) {
			Logger.error('Error calling API: ' + ex.getMessage());
		}

		return null;
	}
}
