/**
 * Service class responsible for making callouts to the Kaleidoscope API
 * to submit policy summary data and handle the structured response.
 */
@SuppressWarnings('PMD.ApexSuggestUsingNamedCred')
public with sharing class RI_PolicySummaryCalloutService {
	/**
	 * Sends summary request for each policy and parses the response to extract useful information.
	 *
	 * @param summaryRequestBodies Map of policy Ids to their structured data (as JSON).
	 */
	public static final String SUMMARY_URI = 'api/v1/docuparser/summary';
	public static final String ERROR_MESSAGE = 'Token could not be generated';

	public static List<RI_KaleidoscopeSummaryResponse.Data> callOut(Map<Id, String> summaryRequestBodies) {
		System.debug('Final Summary Request Bodies: ' + summaryRequestBodies.size());

		List<RI_KaleidoscopeSummaryResponse.Data> responses = new List<RI_KaleidoscopeSummaryResponse.Data>();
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
				return responses;
			}
		} catch (Exception e) {
			Logger.error('Failed to retrieve Kaleidoscope token: ' + e.getMessage());
			return responses;
		}

		Http http = new Http();

		for (String policyId : summaryRequestBodies.keySet()) {
			String requestBody = summaryRequestBodies.get(policyId);

			HttpRequest req = new HttpRequest();
			req.setEndpoint(settings.url__c + SUMMARY_URI);
			req.setMethod('POST');
			req.setHeader('Content-Type', 'application/json');
			req.setHeader('Authorization', 'Bearer ' + token);
			req.setTimeout(120000);
			req.setBody(requestBody);

			try {
				HTTPResponse res = http.send(req);
				Logger.info('API Response for policy ' + policyId + ': ' + res.getBody());

				RI_KaleidoscopeSummaryResponse parsedResponse = (RI_KaleidoscopeSummaryResponse) JSON.deserialize(
					res.getBody(),
					RI_KaleidoscopeSummaryResponse.class
				);

				if (parsedResponse != null && parsedResponse.data != null) {
					String summaryId = parsedResponse.data.summary_id;
					String humanSummary = parsedResponse.data.human_summary;
					responses.add(parsedResponse.data);
					// Store or log the summary information
					Logger.info('Summary ID: ' + summaryId);
					Logger.info('Human Summary: ' + humanSummary);
				} else {
					Logger.warn('Parsed response missing data for policy: ' + policyId);
				}
			} catch (Exception ex) {
				Logger.error('Error calling API for policy ' + policyId + ': ' + ex.getMessage());
			}
		}

		Logger.saveLog();
		return responses;
	}
}
