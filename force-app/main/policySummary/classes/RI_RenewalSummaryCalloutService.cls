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
    public static final String RENEWAL_URI = 'api/v1/docuparser/policydifferences';
    public static final String COMPARE_URI = 'api/v1/docuparser/compare';

    public static RI_KaleidoscopeSummaryResponse.Data callOut(
        String requestBody,
        RI_Kaleidoscope_Creds__c settings,
        String summaryType
    ) {
        Logger.info('Renewal Summary Request Bodies: ' + requestBody);

        String endpoint = settings.url__c + (summaryType == 'RENEWAL' ? RENEWAL_URI : COMPARE_URI);

        try {
            HTTPResponse res = RI_KaleidoscopeHTTPService.sendWithTokenRefresh(settings, endpoint, requestBody, 120000);
            Logger.info('API Response for policy: ' + res.getBody());

            if (res.getStatusCode() != 200) {
                Logger.error(
                    'Kaleidoscope renewal call failed. Status: ' +
                        res.getStatusCode() +
                        ' - ' +
                        res.getStatus() +
                        '. Body: ' +
                        res.getBody()
                );
                return null;
            }

            RI_KaleidoscopeSummaryResponse parsedResponse = (RI_KaleidoscopeSummaryResponse) JSON.deserialize(
                res.getBody(),
                RI_KaleidoscopeSummaryResponse.class
            );

            if (parsedResponse != null && parsedResponse.data != null) {
                Logger.info('Comparison ID: ' + parsedResponse.data.comparison_id);
                Logger.info('Comparison Result: ' + parsedResponse.data.comparison_result);
                return parsedResponse.data;
            }
            Logger.warn('Parsed response missing result');
        } catch (Exception ex) {
            Logger.error('Error calling API: ' + ex.getMessage());
        }

        return null;
    }
}
