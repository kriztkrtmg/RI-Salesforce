/**
 * @description Controller for LWC: fetches Athena cross-sell recommendations for an account (and optional policy).
 *              Builds the request via RI_AthenaRecommendationRequestBuilder and calls RI_AthenaRecommendationService.
 * @group Athena
 * @author Sumee
 * @last modified on  : 03-09-2026
 * @last modified by  : Sumee
 */
public with sharing class RI_AthenaRecommendationController {
    /**
     * @description Returns Athena recommendation response JSON for the given account
     *              and optional policy context.
     * @param accountId The Account Id (required).
     * @param policyId Optional Policy Id; when provided, included in the request for context.
     * @return JSON string of the Athena API response (data.recommendations, etc.).
     * @throws AuraHandledException If there is an error getting recommendations.
     */
    @AuraEnabled(cacheable=false)
    public static String getRecommendations(Id accountId, Id policyId) {
        try {
            if (accountId == null) {
                throw new AuraHandledException('Account Id is required.');
            }

            // Build the request payload for Athena
            String payload = RI_AthenaRecommendationRequestBuilder.build(accountId, policyId);

            // Call Athena API via service layer
            String response = RI_AthenaRecommendationService.getRecommendations(payload);

            return response;
        } catch (AuraHandledException e) {
            // Re-throw known handled exceptions
            throw e;
        } catch (Exception e) {
            // Catch unexpected errors
            throw new AuraHandledException('Failed to get recommendations: ' + e.getMessage());
        }
    }
}
