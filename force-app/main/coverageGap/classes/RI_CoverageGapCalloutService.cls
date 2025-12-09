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
                Integer statusCode = res.getStatusCode();
                
                // Validate HTTP status codes
                if (statusCode >= 200 && statusCode < 300) {
                    // Success status codes (200-299)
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
                } else if (statusCode >= 400 && statusCode < 500) {
                    // Client error status codes (400-499)
                    String errorType = getClientErrorType(statusCode);
                    Logger.error('Coverage Gap API returned client error for policy ' + policyId + ': ' + errorType + ' (Status: ' + statusCode + ') - Response: ' + res.getBody());
                    continue;
                } else if (statusCode >= 500 && statusCode < 600) {
                    // Server error status codes (500-599)
                    Logger.error('Coverage Gap API returned server error for policy ' + policyId + ': Server Error (Status: ' + statusCode + ') - Response: ' + res.getBody());
                    continue;
                } else {
                    // Other status codes (1xx, 3xx, etc.)
                    Logger.error('Coverage Gap API returned unexpected status code for policy ' + policyId + ': ' + statusCode + ' - Response: ' + res.getBody());
                    continue;
                }
            } catch (Exception ex) {
                Logger.error('Error calling Coverage Gap API for policy ' + policyId + ': ' + ex.getMessage());
            }
        }

        return responses;
    }

    /**
     * @description Returns a descriptive error type string for client error status codes
     * @param statusCode HTTP status code
     * @return String Descriptive error type
     */
    private static String getClientErrorType(Integer statusCode) {
        switch on statusCode {
            when 400 {
                return 'Bad Request';
            }
            when 401 {
                return 'Unauthorized';
            }
            when 403 {
                return 'Forbidden';
            }
            when 404 {
                return 'Not Found';
            }
            when 408 {
                return 'Request Timeout';
            }
            when 409 {
                return 'Conflict';
            }
            when 422 {
                return 'Unprocessable Entity';
            }
            when 429 {
                return 'Too Many Requests';
            }
            when else {
                return 'Client Error';
            }
        }
    }
}
