/**
 * @description Calculator class for determining premium categories based on policy types and amounts.
 * This class contains the business logic for categorizing policies and accounts based on premium thresholds.
 *
 * @author Sumee
 * @created 2025
 */
public with sharing class RI_PremiumCategoryCalculator {
    // Policy type to premium threshold mappings
    private static final Map<String, PremiumThresholds> POLICY_TYPE_THRESHOLDS = new Map<String, PremiumThresholds>{
        // Personal Auto
        'Personal Auto' => new PremiumThresholds(3200, 1600),
        // Homeowners
        'Homeowners' => new PremiumThresholds(5000, 2000),
        // Dwelling Fire
        'Dwelling Fire' => new PremiumThresholds(4000, 1900),
        // Flood
        'Flood' => new PremiumThresholds(2000, 900),
        // All other personal department policies
        'Accident' => new PremiumThresholds(2000, 800),
        'Animal Liability' => new PremiumThresholds(2000, 800),
        'Condominium' => new PremiumThresholds(2000, 800),
        'Earthquake' => new PremiumThresholds(2000, 800),
        'Excess Flood' => new PremiumThresholds(2000, 800),
        'Excess Liability' => new PremiumThresholds(2000, 800),
        'Fine Arts' => new PremiumThresholds(2000, 800),
        'Glass' => new PremiumThresholds(2000, 800),
        'Golf Cart' => new PremiumThresholds(2000, 800),
        'Identity Theft' => new PremiumThresholds(2000, 800),
        'Installation / Builders Risk' => new PremiumThresholds(2000, 800),
        'Life' => new PremiumThresholds(2000, 800),
        'Mobile Homeowners' => new PremiumThresholds(2000, 800),
        'Motorcycle' => new PremiumThresholds(2000, 800),
        'Personal & Premises Liability' => new PremiumThresholds(2000, 800),
        'Personal Inland Marine' => new PremiumThresholds(2000, 800),
        'Personal Liability' => new PremiumThresholds(2000, 800),
        'Personal Package' => new PremiumThresholds(2000, 800),
        'Personal Umbrella' => new PremiumThresholds(2000, 800),
        'Pet Insurance' => new PremiumThresholds(2000, 800),
        'Recreational Vehicles' => new PremiumThresholds(2000, 800),
        'Renters' => new PremiumThresholds(2000, 800),
        'Scheduled Property' => new PremiumThresholds(2000, 800),
        'Small Farm/Ranch' => new PremiumThresholds(2000, 800),
        'Travel' => new PremiumThresholds(2000, 800),
        'Valuable Papers' => new PremiumThresholds(2000, 800),
        'Watercraft' => new PremiumThresholds(2000, 800),
        'Wind Policies' => new PremiumThresholds(2000, 800),
        'Yacht' => new PremiumThresholds(2000, 800),
        // General Liability (Commercial Policies)
        'General Liability' => new PremiumThresholds(4000, 1000),
        // Worker's Compensation (Commercial Policies)
        'Worker\'s Compensation' => new PremiumThresholds(5000, 2000),
        // All others (Commercial & Trucking)
        'Accountants Professional' => new PremiumThresholds(8000, 2000),
        'Agricultural Output Program' => new PremiumThresholds(8000, 2000),
        'Agriculture Liability' => new PremiumThresholds(8000, 2000),
        'Agriculture Property' => new PremiumThresholds(8000, 2000),
        'Agriculture Package' => new PremiumThresholds(8000, 2000),
        'Accident' => new PremiumThresholds(8000, 2000),
        'Agriculture Scheduled & Unscheduled Personal Property' => new PremiumThresholds(8000, 2000),
        'Architects Professional' => new PremiumThresholds(8000, 2000),
        'Artisans' => new PremiumThresholds(8000, 2000),
        'Aviation' => new PremiumThresholds(8000, 2000),
        'Boiler And Machinery' => new PremiumThresholds(8000, 2000),
        'BOP Liability' => new PremiumThresholds(8000, 2000),
        'BOP Property' => new PremiumThresholds(8000, 2000),
        'Business Automobile' => new PremiumThresholds(8000, 2000),
        'Business Owners' => new PremiumThresholds(8000, 2000),
        'Commercial Articles' => new PremiumThresholds(8000, 2000),
        'Commercial Cyber And Privacy Liability' => new PremiumThresholds(8000, 2000),
        'Commercial Fire' => new PremiumThresholds(8000, 2000),
        'Commercial Inland Marine' => new PremiumThresholds(8000, 2000),
        'Commercial Output Program' => new PremiumThresholds(8000, 2000),
        'Commercial Package' => new PremiumThresholds(8000, 2000),
        'Commercial Property' => new PremiumThresholds(8000, 2000),
        'Commercial Umbrella' => new PremiumThresholds(8000, 2000),
        'Computers' => new PremiumThresholds(8000, 2000),
        'Consulting Agreement' => new PremiumThresholds(8000, 2000),
        'Contractor\'s Equipment Floater' => new PremiumThresholds(8000, 2000),
        'Contractors Special Liability' => new PremiumThresholds(8000, 2000),
        'Crime' => new PremiumThresholds(8000, 2000),
        'Directors And Officers' => new PremiumThresholds(8000, 2000),
        'Electronic Data Processing' => new PremiumThresholds(8000, 2000),
        'Employers Liability' => new PremiumThresholds(8000, 2000),
        'Employment Practices Liability' => new PremiumThresholds(8000, 2000),
        'Equine Liability' => new PremiumThresholds(8000, 2000),
        'Errors And Omissions' => new PremiumThresholds(8000, 2000),
        'Fiduciary' => new PremiumThresholds(8000, 2000),
        'Garage And Dealers' => new PremiumThresholds(8000, 2000),
        'Garage Keepers Legal Liability' => new PremiumThresholds(8000, 2000),
        'Inland Marine' => new PremiumThresholds(8000, 2000),
        'Insurance Agents' => new PremiumThresholds(8000, 2000),
        'Internet Liability' => new PremiumThresholds(8000, 2000),
        'Joint Apprentice Training Committee' => new PremiumThresholds(8000, 2000),
        'Kidnap and Ransom' => new PremiumThresholds(8000, 2000),
        'Lawyers Professional' => new PremiumThresholds(8000, 2000),
        'Liquor Liability' => new PremiumThresholds(8000, 2000),
        'Livestock Mortality' => new PremiumThresholds(8000, 2000),
        'Media Professional' => new PremiumThresholds(8000, 2000),
        'Medical Professional Liability' => new PremiumThresholds(8000, 2000),
        'Miscellaneous Professional Liability' => new PremiumThresholds(8000, 2000),
        'Motor Carrier' => new PremiumThresholds(8000, 2000),
        'Motor Truck Cargo' => new PremiumThresholds(8000, 2000),
        'Municipal Fiduciary Liability' => new PremiumThresholds(8000, 2000),
        'Non Profit Directors & Officers' => new PremiumThresholds(8000, 2000),
        'Non-Trucking Liability' => new PremiumThresholds(8000, 2000),
        'Occupational Accident' => new PremiumThresholds(8000, 2000),
        'Ocean Marine' => new PremiumThresholds(8000, 2000),
        'Open Cargo' => new PremiumThresholds(8000, 2000),
        'Owners & Contractors' => new PremiumThresholds(8000, 2000),
        'Physical Damage' => new PremiumThresholds(8000, 2000),
        'Physicians And Surgeons' => new PremiumThresholds(8000, 2000),
        'Pollution Liability' => new PremiumThresholds(8000, 2000),
        'Railroad Protective Liability' => new PremiumThresholds(8000, 2000),
        'Retirement Plan' => new PremiumThresholds(8000, 2000),
        'Self-Funded RX' => new PremiumThresholds(8000, 2000),
        'Signs' => new PremiumThresholds(8000, 2000),
        'Social Media' => new PremiumThresholds(8000, 2000),
        'Special Event' => new PremiumThresholds(8000, 2000),
        'Special Multi-Peril' => new PremiumThresholds(8000, 2000),
        'Stop-Loss' => new PremiumThresholds(8000, 2000),
        'Surety' => new PremiumThresholds(8000, 2000),
        'Tail Coverage' => new PremiumThresholds(8000, 2000),
        'Transportation' => new PremiumThresholds(8000, 2000),
        'Truckers' => new PremiumThresholds(8000, 2000),
        'Trustee Fiduciary Liability' => new PremiumThresholds(8000, 2000),
        'Union Liability' => new PremiumThresholds(8000, 2000),
        'Workplace Violence' => new PremiumThresholds(8000, 2000)
    };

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
     * @description Determines the category for a single policy based on its type and premium amount.
     * Uses the predefined thresholds for different policy types to categorize the policy
     * as High, Medium, or Low based on the premium amount.
     *
     * @param policy The policy record to categorize
     * @return Category string (High, Medium, or Low) based on policy type and premium amount
     */
    public static String getPolicyCategory(VRNA__Policy__c policy) {
        if (policy.VRNA__Policy_Type__c == null || policy.VRNA__Initial_Premium_Amount__c == null) {
            return 'Low';
        }

        PremiumThresholds thresholds = getThresholdsForPolicyType(policy.VRNA__Policy_Type__c);
        return categorizeByPremium(policy.VRNA__Initial_Premium_Amount__c, thresholds);
    }

    /**
     * @description Gets premium thresholds for a specific policy type.
     *
     * @param policyType The policy type to get thresholds for
     * @return PremiumThresholds object for the policy type
     */
    private static PremiumThresholds getThresholdsForPolicyType(String policyType) {
        PremiumThresholds thresholds = POLICY_TYPE_THRESHOLDS.get(policyType);

        // If no specific thresholds found, use default commercial thresholds
        if (thresholds == null) {
            thresholds = new PremiumThresholds(8000, 2000);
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
