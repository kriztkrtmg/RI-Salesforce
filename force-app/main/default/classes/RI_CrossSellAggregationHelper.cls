/**
 * @description Persists Athena cross-sell aggregation onto policy fields:
 *              Cross_Sell_Opportunities__c (count) and Cross_Sell_Value__c (sum of estimated_premium).
 *              Live page-view path only — called from RI_AthenaRecommendationController after an
 *              Athena 200 response, reusing the response in hand (no extra callout).
 */
public with sharing class RI_CrossSellAggregationHelper {
    /**
     * @description Page-view write-through. Given an Athena response we already have (e.g. from the LWC
     *              path through RI_AthenaRecommendationController), persist the count + sum onto every
     *              policy on the account. No additional callout — reuses the response in hand.
     *              Caller is expected to wrap in try/catch so a write failure does not break page render.
     * @param accountId The account whose policies should be updated.
     * @param responseBody Raw Athena response body (JSON string) returned by RI_AthenaRecommendationService.
     */
    public static void persistFromResponse(Id accountId, String responseBody) {
        if (accountId == null) {
            return;
        }

        AggregationResult result = parseResponse(responseBody);

        List<VRNA__Policy__c> policies = [
            SELECT Id, Cross_Sell_Opportunities__c, Cross_Sell_Value__c
            FROM VRNA__Policy__c
            WHERE VRNA__Account__c = :accountId
        ];
        if (policies.isEmpty()) {
            return;
        }

        Map<Id, VRNA__Policy__c> updates = new Map<Id, VRNA__Policy__c>();
        applyToPolicies(policies, result, updates);

        if (!updates.isEmpty()) {
            Database.update(updates.values(), false);
        }
    }

    /**
     * @description Parses an Athena response body into an AggregationResult.
     *              Filters out recommendations with eligible == false (matches the LWC).
     *              Treats null estimated_premium as 0.
     * @param responseBody The raw JSON returned by RI_AthenaRecommendationService.
     * @return AggregationResult (count + sum). Never null for parseable input.
     */
    @TestVisible
    private static AggregationResult parseResponse(String responseBody) {
        AggregationResult agg = new AggregationResult();
        if (String.isBlank(responseBody)) {
            return agg;
        }

        Map<String, Object> parsed;
        try {
            parsed = (Map<String, Object>) JSON.deserializeUntyped(responseBody);
        } catch (Exception e) {
            Logger.error('Athena cross-sell parse failed: ' + e.getMessage());
            return agg;
        }

        Object dataObj = parsed.get('data');
        if (!(dataObj instanceof Map<String, Object>)) {
            return agg;
        }
        Map<String, Object> data = (Map<String, Object>) dataObj;

        Object recsObj = data.get('recommendations');
        if (!(recsObj instanceof List<Object>)) {
            return agg;
        }

        for (Object rawRec : (List<Object>) recsObj) {
            if (!(rawRec instanceof Map<String, Object>)) {
                continue;
            }
            Map<String, Object> rec = (Map<String, Object>) rawRec;
            if (rec.get('eligible') == false) {
                continue;
            }
            agg.count++;
            agg.sum += toDecimal(rec.get('estimated_premium'));
        }
        return agg;
    }

    /**
     * @description Coerces an untyped JSON numeric (Integer/Long/Decimal/Double) into a Decimal. Null → 0.
     */
    private static Decimal toDecimal(Object value) {
        if (value == null) {
            return 0;
        }
        if (value instanceof Integer) {
            return (Integer) value;
        }
        if (value instanceof Long) {
            return (Long) value;
        }
        if (value instanceof Decimal) {
            return (Decimal) value;
        }
        if (value instanceof Double) {
            return (Decimal) ((Double) value);
        }
        return 0;
    }

    /**
     * @description Applies the per-account aggregation to every policy on that account, only
     *              writing changed values into the shared updates map.
     */
    private static void applyToPolicies(
        List<VRNA__Policy__c> accountPolicies,
        AggregationResult result,
        Map<Id, VRNA__Policy__c> policiesToUpdate
    ) {
        for (VRNA__Policy__c policy : accountPolicies) {
            VRNA__Policy__c updated = null;
            if (!equalsDecimal(policy.Cross_Sell_Opportunities__c, result.count)) {
                updated = RI_PolicyRiskFlagging.getOrCreateUpdatedPolicy(policy.Id, policiesToUpdate);
                updated.Cross_Sell_Opportunities__c = result.count;
            }
            if (!equalsDecimal(policy.Cross_Sell_Value__c, result.sum)) {
                if (updated == null) {
                    updated = RI_PolicyRiskFlagging.getOrCreateUpdatedPolicy(policy.Id, policiesToUpdate);
                }
                updated.Cross_Sell_Value__c = result.sum;
            }
        }
    }

    /**
     * @description Null-safe Decimal equality. Treats null as not equal to a non-null value.
     */
    private static Boolean equalsDecimal(Decimal existing, Decimal newValue) {
        if (existing == null && newValue == null) {
            return true;
        }
        if (existing == null || newValue == null) {
            return false;
        }
        return existing == newValue;
    }

    /**
     * @description Internal struct for one account's aggregated cross-sell numbers.
     */
    @TestVisible
    private class AggregationResult {
        @TestVisible
        Integer count = 0;
        @TestVisible
        Decimal sum = 0;
    }
}
