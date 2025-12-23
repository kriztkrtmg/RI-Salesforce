/**
 * @description Calculator class for determining premium categories based on policy types and amounts.
 * This class contains the business logic for categorizing policies and accounts based on premium thresholds.
 *
 * @author Sumee
 * @created 2025
 */
public with sharing class RI_PremiumCategoryCalculator {
    // Only policy types with custom thresholds are defined here.
    // All other policy types will automatically use department-based defaults:
    // - Department based Personal: High >= 2000, Medium > 800, Low <= 800
    // - Department based Commercial/Trucking: High >= 8000, Medium >= 2000, Low < 2000
    // New policy types automatically get correct thresholds without code changes.
    private static final Map<String, PremiumThresholds> POLICY_TYPE_EXCEPTIONS = new Map<String, PremiumThresholds>{
        // Personal exceptions (only policy types with custom thresholds)
        'Personal Auto|Personal' => new PremiumThresholds(3200, 1601),
        'Homeowners|Personal' => new PremiumThresholds(5000, 2000),
        'Dwelling Fire|Personal' => new PremiumThresholds(4000, 1900),
        'Flood|Personal' => new PremiumThresholds(2000, 900),
        // Commercial exceptions (only policy types with custom thresholds)
        'General Liability|Commercial' => new PremiumThresholds(4000, 1000),
        'Worker\'s Compensation|Commercial' => new PremiumThresholds(5000, 2200)
    };

    // Department-based default thresholds
    private static final PremiumThresholds PERSONAL_DEFAULT = new PremiumThresholds(2000, 801);
    private static final PremiumThresholds COMMERCIAL_DEFAULT = new PremiumThresholds(8000, 2000);

    /**
     * @description Calculates the premium category for each account based on their policies.
     * For each account, determines the highest category among all its policies and assigns
     * that category to the account.
     *
     * @param accountPoliciesMap Map of Account ID to list of policies for that account
     * @return Map of Account ID to the calculated premium category (High, Medium, or Low)
     */
    public static Map<Id, String> calculatePremiumCategories(Map<Id, List<VRNA__Policy__c>> accountPoliciesMap) {
        Map<Id, String> accountCategoryMap = new Map<Id, String>();

        for (Id accountId : accountPoliciesMap.keySet()) {
            List<VRNA__Policy__c> policies = accountPoliciesMap.get(accountId);
            String highestCategory = 'Low'; // Default to lowest category

            for (VRNA__Policy__c policy : policies) {
                String policyCategory = getPolicyCategory(policy);
                highestCategory = getHigherCategory(highestCategory, policyCategory);
            }

            accountCategoryMap.put(accountId, highestCategory);
        }

        return accountCategoryMap;
    }

    /**
     * @description Determines the category for a single policy based on its type, department, and premium amount.
     * Checks for custom thresholds first, then uses department-based defaults.
     *
     * @param policy The policy record to categorize
     * @return Category string (High, Medium, or Low) based on policy type, department, and premium amount
     */
    public static String getPolicyCategory(VRNA__Policy__c policy) {
        if (policy.VRNA__Policy_Type__c == null || policy.VRNA__Initial_Premium_Amount__c == null) {
            return 'Low';
        }

        PremiumThresholds thresholds = getThresholdsForPolicyType(
            policy.VRNA__Policy_Type__c,
            policy.VRNA__Department__c
        );
        return categorizeByPremium(policy.VRNA__Initial_Premium_Amount__c, thresholds);
    }

    /**
     * @description Gets premium thresholds for a specific policy type and department.
     * Checks for custom thresholds first, then uses department-based defaults.
     *
     * This design ensures:
     * - New Personal policy types automatically get Personal defaults (2000, 800)
     * - New Commercial/Trucking policy types automatically get Commercial defaults (8000, 2000)
     * - Only policy types with custom thresholds need to be added to the custom thresholds map
     *
     * @param policyType The policy type to get thresholds for
     * @param department The department (Personal, Commercial, Trucking, etc.) to get thresholds for
     * @return PremiumThresholds object for the policy type and department
     */
    private static PremiumThresholds getThresholdsForPolicyType(String policyType, String department) {
        PremiumThresholds thresholds = null;

        // Step 1: Check for custom thresholds (exceptions) if department is provided
        if (String.isNotBlank(department) && String.isNotBlank(policyType)) {
            String compositeKey = policyType + '|' + department;
            thresholds = POLICY_TYPE_EXCEPTIONS.get(compositeKey);
        }

        // Step 2: If no custom thresholds found, use department-based defaults
        if (thresholds == null) {
            if (String.isNotBlank(department) && department == 'Personal') {
                thresholds = PERSONAL_DEFAULT;
            } else {
                // Default for Commercial, Trucking, and any other departments
                thresholds = COMMERCIAL_DEFAULT;
            }
        }

        return thresholds;
    }

    /**
     * @description Categorizes a premium amount based on thresholds.
     *
     * @param premium The premium amount to categorize
     * @param thresholds The thresholds to use for categorization
     * @return Category string (High, Medium, or Low)
     */
    private static String categorizeByPremium(Decimal premium, PremiumThresholds thresholds) {
        if (premium >= thresholds.highThreshold) {
            return 'High';
        }

        if (premium >= thresholds.mediumThreshold) {
            return 'Medium';
        }

        return 'Low';
    }

    /**
     * @description Compares two categories and returns the higher one based on the hierarchy:
     * High > Medium > Low. This method is used to determine the highest category among
     * multiple policies for an account.
     *
     * @param category1 First category to compare
     * @param category2 Second category to compare
     * @return The higher category between the two inputs
     */
    public static String getHigherCategory(String category1, String category2) {
        return determineHigherCategory(category1, category2);
    }

    /**
     * @description Determines the higher category using simplified logic.
     *
     * @param cat1 First category
     * @param cat2 Second category
     * @return The higher category
     */
    private static String determineHigherCategory(String cat1, String cat2) {
        if (cat1 == 'High' || cat2 == 'High') {
            return 'High';
        }

        if (cat1 == 'Medium' || cat2 == 'Medium') {
            return 'Medium';
        }

        return 'Low';
    }

    /**
     * @description Inner class to hold premium thresholds for different policy types.
     * This class encapsulates the high and medium threshold values used to categorize
     * policies based on their premium amounts.
     */
    public class PremiumThresholds {
        public Decimal highThreshold;
        public Decimal mediumThreshold;

        /**
         * @description Constructor for PremiumThresholds class
         * @param highThreshold The premium amount above which a policy is categorized as High
         * @param mediumThreshold The premium amount above which a policy is categorized as Medium (but below highThreshold)
         */
        public PremiumThresholds(Decimal highThreshold, Decimal mediumThreshold) {
            this.highThreshold = highThreshold;
            this.mediumThreshold = mediumThreshold;
        }
    }
}
