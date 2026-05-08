/**
 * @description Controller for LWC: fetches Athena cross-sell recommendations for an account (and optional policy).
 *              Builds the request via RI_AthenaRecommendationRequestBuilder and calls RI_AthenaRecommendationService.
 * @group Athena
 * @author Sumee
 * @last modified on  : 04-13-2026
 * @last modified by  : Sumee
 */
public with sharing class RI_AthenaRecommendationController {
    /**
     * @description JSON shape for empty state so the widget shows no recommendations without error (AC: no error when no recommendations).
     */
    private static final String EMPTY_RECOMMENDATIONS_JSON = '{"data":{"recommendations":[],"current_products":[]}}';

    private static final Map<String, String> SOURCE_TO_WORKFLOW = new Map<String, String>{
        'newBusiness' => 'sfdc-quick-create',
        'policy' => 'sfdc-policy-page'
    };

    /**
     * @description Returns Athena recommendation response JSON for the given account
     *              and optional policy context.
     * @param accountId The Account Id (required).
     * @param policyId Optional Policy Id; when provided, included in the request for context.
     * @param source Cross-sell source for Athena/Fenris: {@code policy} (cache-only), {@code newBusiness} or blank for live Fenris. Null defaults to {@code policy} in the request builder.
     * @return JSON string of the Athena API response (data.recommendations, etc.).
     * @throws AuraHandledException If there is an error getting recommendations.
     */
    @AuraEnabled(cacheable=false)
    public static String getRecommendations(Id accountId, Id policyId, String source) {
        try {
            if (accountId == null) {
                throw new AuraHandledException('Account Id is required.');
            }

            // If account has any CL policy, remove recommendations entirely.
            if (RI_AthenaRecommendationRequestBuilder.accountHasAnyCLPolicy(accountId)) {
                return EMPTY_RECOMMENDATIONS_JSON;
            }

            // If account has no mappable products (e.g. commercial-only), return empty state without calling API
            List<String> currentProducts = RI_AthenaRecommendationRequestBuilder.getCurrentProductsForAccount(
                accountId
            );
            if (currentProducts == null || currentProducts.isEmpty()) {
                return EMPTY_RECOMMENDATIONS_JSON;
            }

            // Build the request payload for Athena
            String payload = RI_AthenaRecommendationRequestBuilder.build(accountId, policyId, source);

            // Call Athena API via service layer
            String workflowSource = SOURCE_TO_WORKFLOW.get(source);
            if (String.isBlank(workflowSource)) {
                workflowSource = SOURCE_TO_WORKFLOW.get('policy');
            }
            String response = RI_AthenaRecommendationService.getRecommendations(payload, workflowSource);

            // Page-view write-through: persist count + sum of estimated_premium onto policies for this
            // account using the response we already have (no extra callout). Failures here must never
            // break the page render — they are logged and swallowed.
            try {
                RI_CrossSellAggregationHelper.persistFromResponse(accountId, response);
            } catch (Exception persistError) {
                Logger.error(
                    'Cross-sell persist on page view failed for ' + accountId + ': ' + persistError.getMessage()
                );
            }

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
