/**
 * @description Service class responsible for making callouts to the Coverage Gap Analysis API
 * to submit policy coverage data and handle the structured response.
 * @author Davleen Kaur
 * @date 2025-09-18
 * @group Coverage Gap
 */
@SuppressWarnings('PMD.ApexSuggestUsingNamedCred')
public with sharing class RI_CoverageGapCalloutService {
    
    /**
     * Sends coverage analysis request for each policy and parses the response to extract useful information.
     *
     * @param coverageRequestBodies Map of policy Ids to their structured data (as JSON).
     * @param settings Custom settings containing API credentials and endpoint.
     * @return List<RI_CoverageGapResponse.Data> List of coverage analysis responses.
     */
    /**
     * @description URI endpoint for the Coverage Gap Analysis API
     */
    public static final String COVERAGE_ANALYSIS_URI = 'api/v1/policy/coverage_analysis';

    /**
     * @description Sends coverage analysis request for each policy and parses the response to extract useful information.
     * @param coverageRequestBodies Map of policy Ids to their structured data (as JSON).
     * @param settings Custom settings containing API credentials and endpoint.
     * @return List<RI_CoverageGapResponse.Data> List of coverage analysis responses.
     */
    public static List<RI_CoverageGapResponse.Data> callOut(
        Map<Id, String> coverageRequestBodies,
        RI_Kaleidoscope_Creds__c settings
    ) {
        Logger.debug('Coverage Gap Analysis Request Bodies: ' + coverageRequestBodies.size());

        List<RI_CoverageGapResponse.Data> responses = new List<RI_CoverageGapResponse.Data>();
        String token;
        
        try {
            token = RI_KaleidoscopeHTTPService.getToken(settings);
            if (token == null) {
                Logger.error('Failed to retrieve coverage gap analysis token');
                return responses;
            }
        } catch (Exception e) {
            Logger.error('Failed to retrieve coverage gap analysis token: ' + e.getMessage());
            return responses;
        }

        Http http = new Http();

        for (String policyId : coverageRequestBodies.keySet()) {
            String requestBody = coverageRequestBodies.get(policyId);

            HttpRequest req = new HttpRequest();
            req.setEndpoint(settings.url__c + COVERAGE_ANALYSIS_URI);
            req.setMethod('POST');
            req.setHeader('Content-Type', 'application/json');
            req.setHeader('Authorization', 'Bearer ' + token);
            req.setTimeout(120000);
            req.setBody(requestBody);

            try {
                HTTPResponse res = http.send(req);
                Logger.info('Coverage Gap API Response for policy ' + policyId + ': ' + res.getBody());

                RI_CoverageGapResponse parsedResponse = (RI_CoverageGapResponse) JSON.deserialize(
                    res.getBody(),
                    RI_CoverageGapResponse.class
                );

                if (parsedResponse != null && parsedResponse.data != null) {
                    responses.add(parsedResponse.data);
                    Logger.info('Coverage Gap Analysis completed for policy: ' + policyId);
                } else {
                    Logger.warn('Parsed response missing data for policy: ' + policyId);
                }
            } catch (Exception ex) {
                Logger.error('Error calling Coverage Gap API for policy ' + policyId + ': ' + ex.getMessage());
            }
        }

        return responses;
    }
}
