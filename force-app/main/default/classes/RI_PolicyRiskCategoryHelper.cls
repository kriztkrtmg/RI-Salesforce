/**
 * @name RI_PolicyRiskCategoryHelper
 * @description Helper class for calculating and updating the Risk Category on VRNA__Policy__c records
 *              based on multiple multi-select risk-related fields.
 * @author Ranjan Koirala
 * @date 2025-07-18
 */
public with sharing class RI_PolicyRiskCategoryHelper {
    /**
     * @description Static map of risk flags to their corresponding category and precedence.
     * Lower precedence number = higher severity.
     */
    private static final Map<String, RiskFlagMeta> FLAG_METADATA = new Map<String, RiskFlagMeta>{
        // 'Carrier_Non_Renewal' => new RiskFlagMeta('Critical', 1),
        'Monoline_Policy' => new RiskFlagMeta('High', 2),
        // 'Premium_Increase_Greater_Than_25' => new RiskFlagMeta('High', 2),  // VRNA-11534 — picklist value retired; restore via Renewal_Price_Increase_Pct__c rewrite
        'Inactive_Producer' => new RiskFlagMeta('High', 2),
        'Recent_Change_in_Producer' => new RiskFlagMeta('High', 2),
        'Recent_Change_in_Service_Staff' => new RiskFlagMeta('High', 2),
        'High_Premium_Value' => new RiskFlagMeta('High', 2),
        'Recent_Claims_Filed' => new RiskFlagMeta('High', 2),
        // 'Excess_and_Surplus' => new RiskFlagMeta('High', 2),
        'No_Recent_Contact' => new RiskFlagMeta('High', 2),
        'Carrier_De_Population' => new RiskFlagMeta('High', 2)
        // 'Premium_Increase_15_to_24' => new RiskFlagMeta('Moderate', 3),     // VRNA-11534 — picklist value retired
        // 'Premium_Increase_0_to_14' => new RiskFlagMeta('Low', 4)            // VRNA-11534 — picklist value retired
    };

    /**
     * @description Wrapper class that holds the risk category and precedence (priority order) for each flag.
     */
    public class RiskFlagMeta {
        public String category;
        public Integer precedence;

        /**
         * @description Constructor for RiskFlagMeta.
         *
         * @param category The risk category.
         * @param precedence The precedence of the risk flag.
         */
        public RiskFlagMeta(String category, Integer precedence) {
            this.category = category;
            this.precedence = precedence;
        }
    }

    /**
     * @description Evaluates the highest risk category for a policy.
     * @param policies The policies to evaluate.
     * @return The policies with the updated risk category.
     */
    public static List<VRNA__Policy__c> evaluateUpdatedRiskCategory(VRNA__Policy__c[] policies) {
        for (VRNA__Policy__c policy : policies) {
            String evaluatedCategory = evaluateHighestRiskCategory(policy);
            if (policy.Risk_Category__c != evaluatedCategory) {
                policy.Risk_Category__c = evaluatedCategory;
            }
        }
        return policies;
    }

    /**
     * @method evaluateHighestRiskCategory
     * @description
     * Determines the most severe risk category for a policy based on all selected flags
     * and the lowest precedence value among them.
     *
     * @param policy The policy record being evaluated.
     * @return The highest risk category found (based on precedence).
     */
    private static String evaluateHighestRiskCategory(VRNA__Policy__c policy) {
        Integer bestPrecedence = 5;
        String bestCategory;

        for (String flag : extractAllRiskFlags(policy)) {
            if (FLAG_METADATA.containsKey(flag)) {
                RiskFlagMeta meta = FLAG_METADATA.get(flag);
                if (meta.precedence < bestPrecedence) {
                    bestPrecedence = meta.precedence;
                    bestCategory = meta.category;
                }
            }
        }
        return bestCategory;
    }

    /**
     * @method extractAllRiskFlags
     * @description
     * Parses and trims all multi-select risk fields from the policy and returns
     * a combined list of individual flags.
     *
     * @param policy The policy record from which to extract flags.
     * @return List of all trimmed individual flag strings.
     */
    private static List<String> extractAllRiskFlags(VRNA__Policy__c policy) {
        List<String> allFlags = new List<String>();
        List<String> fieldValues = new List<String>{
            policy.Carrier_Related_Risk__c,
            policy.Claims_Related_Risk__c,
            policy.Coverage_Related_Risk__c,
            policy.Documents_Related_Risk__c,
            policy.Engagement_Related_Risk__c,
            policy.Payment_Related_Risk__c,
            policy.People_Related_Risk__c,
            policy.Risk_Profile_Related_Risk__c,
            policy.Service_Related_Risks__c
        };

        for (String fieldVal : fieldValues) {
            if (!String.isBlank(fieldVal)) {
                for (String flag : fieldVal.split(';')) {
                    if (policy.VRNA__Policy_Type__c != 'Personal Auto' && flag == 'Recent_Claims_Filed') {
                        continue;
                    } else {
                        allFlags.add(flag.trim());
                    }
                }
            }
        }
        return allFlags;
    }
}
