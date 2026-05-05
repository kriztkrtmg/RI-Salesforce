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

    public static List<RI_KaleidoscopeSummaryResponse.Data> callOut(
        Map<Id, String> summaryRequestBodies,
        RI_Kaleidoscope_Creds__c settings
    ) {
        Logger.debug('Final Summary Request Bodies: ' + summaryRequestBodies.size());

        List<RI_KaleidoscopeSummaryResponse.Data> responses = new List<RI_KaleidoscopeSummaryResponse.Data>();
        String endpoint = settings.url__c + SUMMARY_URI;

        for (String policyId : summaryRequestBodies.keySet()) {
            String requestBody = summaryRequestBodies.get(policyId);

            try {
                HTTPResponse res = RI_KaleidoscopeHTTPService.sendWithTokenRefresh(
                    settings,
                    endpoint,
                    requestBody,
                    120000
                );
                Logger.info('API Response for policy ' + policyId + ': ' + res.getBody());

                if (res.getStatusCode() != 200) {
                    Logger.error(
                        'Kaleidoscope summary call failed for policy ' +
                            policyId +
                            '. Status: ' +
                            res.getStatusCode() +
                            ' - ' +
                            res.getStatus() +
                            '. Body: ' +
                            res.getBody()
                    );
                    continue;
                }

                RI_KaleidoscopeSummaryResponse parsedResponse = (RI_KaleidoscopeSummaryResponse) JSON.deserialize(
                    res.getBody(),
                    RI_KaleidoscopeSummaryResponse.class
                );

                if (parsedResponse != null && parsedResponse.data != null) {
                    responses.add(parsedResponse.data);
                    Logger.info('Summary ID: ' + parsedResponse.data.summary_id);
                    Logger.info('Human Summary: ' + parsedResponse.data.human_summary);
                } else {
                    Logger.warn('Parsed response missing data for policy: ' + policyId);
                }
            } catch (Exception ex) {
                Logger.error('Error calling API for policy ' + policyId + ': ' + ex.getMessage());
            }
        }

        return responses;
    }
}
