/**
 * @name RI_PolicyRiskCategoryHelper
 * @description
 * Helper class for calculating and updating the Risk Category on VRNA__Policy__c records
 * based on multiple multi-select risk-related fields. It maps risk flags to categories
 * using defined precedence, supports change tracking, and ensures only relevant updates.
 *
 * @author Ranjan Koirala
 * @date 2025-06-02
 * @modification
 * - Combined insert/update logic with field change tracking.
 * - Introduced flag-to-category mapping with configurable precedence.
 */
public with sharing class RI_PolicyRiskCategoryHelper {
    /**
     * @description Static map of risk flags to their corresponding category and precedence.
     * Lower precedence number = higher severity.
     */
    private static final Map<String, RiskFlagMeta> FLAG_METADATA = new Map<String, RiskFlagMeta>{
        'Carrier_Non_Renewal' => new RiskFlagMeta('Critical', 1),
        'Monoline_Policy' => new RiskFlagMeta('High', 2),
        'Premium_Increase_Greater_Than_25' => new RiskFlagMeta('High', 2),
        'Broker_of_Record_Change' => new RiskFlagMeta('High', 2),
        'Inactive_Producer' => new RiskFlagMeta('High', 2),
        'High_Premium_Value' => new RiskFlagMeta('High', 2),
        'Recent_Claims_Filed' => new RiskFlagMeta('High', 2),
        'Excess_and_Surplus' => new RiskFlagMeta('High', 2),
        'No_Recent_Contact' => new RiskFlagMeta('High', 2),
        'Carrier_De_Population' => new RiskFlagMeta('High', 2),
        'Premium_Increase_15_to_24' => new RiskFlagMeta('Moderate', 3),
        'Premium_Increase_0_to_14' => new RiskFlagMeta('Low', 4)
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
     * @method evaluateUpdatedRiskCategory
     * @description
     * Evaluates whether the Risk_Category__c field should be updated based on changed risk fields.
     * Returns the new category only if it differs from the current one.
     *
     * @param newPolicies The new version of the policy.
     * @param oldPoliciesMap The old version of the policy.
     */
    public static void evaluateUpdatedRiskCategory(
        VRNA__Policy__c[] newPolicies,
        Map<Id, VRNA__Policy__c> oldPoliciesMap
    ) {
        List<VRNA__Policy__c> riskFlagsUpdatedPolicies = new List<VRNA__Policy__c>();
        if (
            Schema.sObjectType.VRNA__Policy__c.isUpdateable() &&
            Schema.sObjectType.VRNA__Policy__c.fields.Risk_Category__c.isUpdateable()
        ) {
            for (VRNA__Policy__c newPolicy : newPolicies) {
                VRNA__Policy__c oldPolicy = oldPoliciesMap.get(newPolicy.Id);
                String evaluatedCategory = evaluateHighestRiskCategory(newPolicy);
                if (haveRiskFlagsChanged(newPolicy, oldPolicy) && newPolicy.Risk_Category__c != evaluatedCategory) {
                    // Create a shallow clone with just the ID and field to update
                    VRNA__Policy__c policyToUpdate = new VRNA__Policy__c(
                        Id = newPolicy.Id,
                        Risk_Category__c = evaluatedCategory
                    );
                    riskFlagsUpdatedPolicies.add(policyToUpdate);
                }
            }

            if (!riskFlagsUpdatedPolicies.isEmpty()) {
                update riskFlagsUpdatedPolicies;
            }
        }
    }

    /**
     * @method haveRiskFlagsChanged
     * @description
     * Determines whether any of the eight risk-related multi-select fields have changed.
     *
     * @param current The current (new) policy.
     * @param previous The previous version of the policy.
     * @return True if any field changed, else false.
     */
    private static Boolean haveRiskFlagsChanged(VRNA__Policy__c current, VRNA__Policy__c previous) {
        return current.Carrier_Related_Risk__c != previous.Carrier_Related_Risk__c ||
            current.Claims_Related_Risk__c != previous.Claims_Related_Risk__c ||
            current.Coverage_Related_Risk__c != previous.Coverage_Related_Risk__c ||
            current.Documents_Related_Risk__c != previous.Documents_Related_Risk__c ||
            current.Engagement_Related_Risk__c != previous.Engagement_Related_Risk__c ||
            current.Payment_Related_Risk__c != previous.Payment_Related_Risk__c ||
            current.People_Related_Risk__c != previous.People_Related_Risk__c ||
            current.Risk_Profile_Related_Risk__c != previous.Risk_Profile_Related_Risk__c;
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
            policy.Risk_Profile_Related_Risk__c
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
