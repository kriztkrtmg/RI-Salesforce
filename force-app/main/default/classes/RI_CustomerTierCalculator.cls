/**
 * @description Utility class for calculating customer tiers based on Premium, Policy Density, and Cross Sell categories
 * @author Sumee
 */
public with sharing class RI_CustomerTierCalculator {
    private static final String HIGH = 'high';
    private static final String MODERATE = 'moderate';
    private static final String MEDIUM = 'medium';
    private static final String LOW = 'low';

    /**
     * @description Inner class to hold tier calculation criteria
     */
    public class TierCriteria {
        public String premium;
        public String policyDensity;
        public String crossSell;

        /**
         * @description Constructor for TierCriteria class
         * @param premium The premium category value
         * @param policyDensity The policy density value
         * @param crossSell The cross sell category value
         */
        public TierCriteria(String premium, String policyDensity, String crossSell) {
            this.premium = normalizeValue(premium);
            this.policyDensity = normalizeValue(policyDensity);
            this.crossSell = normalizeValue(crossSell);
        }

        /**
         * @description Normalizes the input value to lowercase and handles null values
         * @param value The value to normalize
         * @return String The normalized value
         */
        private String normalizeValue(String value) {
            if (value == null) {
                return LOW;
            }
            return value.toLowerCase().trim();
        }
    }

    /**
     * @description Calculates the customer tier based on the provided criteria
     * @param criteria The tier criteria containing premium, policy density, and cross sell values
     * @return String The calculated tier (Diamond, Platinum, Gold, or Silver)
     */
    public static String calculateTier(TierCriteria criteria) {
        if (criteria == null) {
            return 'Silver';
        }

        // Diamond tier - Premium: High, Policy Density: High or Moderate
        if (criteria.premium == HIGH) {
            if (criteria.policyDensity == HIGH || criteria.policyDensity == MODERATE) {
                return 'Diamond';
            }
            return 'Platinum';
        }

        // Gold tier - Premium: Medium
        if (criteria.premium == MEDIUM) {
            return 'Gold';
        }
        return 'Silver';
    }
}
