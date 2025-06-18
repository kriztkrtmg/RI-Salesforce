/**
 * @description Utility class for calculating customer tiers based on Premium, Policy Density, and Cross Sell categories
 * @author Sumee
 */
public with sharing class RI_CustomerTierCalculator {
    private static final String HIGH = 'high';
    private static final String MODERATE = 'moderate';
    private static final String MEDIUM = 'medium';
    private static final String LOW = 'low';

    public class TierCriteria {
        public String premium;
        public String policyDensity;
        public String crossSell;

        public TierCriteria(String premium, String policyDensity, String crossSell) {
            this.premium = normalizeValue(premium);
            this.policyDensity = normalizeValue(policyDensity);
            this.crossSell = normalizeValue(crossSell);

            System.debug(
                LoggingLevel.DEBUG,
                'TierCriteria - Raw values - Premium: ' +
                    premium +
                    ', Policy Density: ' +
                    policyDensity +
                    ', Cross Sell: ' +
                    crossSell
            );
            System.debug(
                LoggingLevel.DEBUG,
                'TierCriteria - Normalized values - Premium: ' +
                    this.premium +
                    ', Policy Density: ' +
                    this.policyDensity +
                    ', Cross Sell: ' +
                    this.crossSell
            );
        }

        private String normalizeValue(String value) {
            if (value == null) {
                return LOW;
            }
            return value.toLowerCase().trim();
        }
    }

    public static String calculateTier(TierCriteria criteria) {
        if (criteria == null) {
            System.debug(LoggingLevel.DEBUG, 'Criteria is null, returning Silver tier');
            return 'Silver';
        }

        System.debug(
            LoggingLevel.DEBUG,
            'Calculating tier for - Premium: ' +
                criteria.premium +
                ', Policy Density: ' +
                criteria.policyDensity +
                ', Cross Sell: ' +
                criteria.crossSell
        );

        // Diamond tier - Premium: High, Policy Density: High or Moderate
        if (criteria.premium == HIGH) {
            System.debug(LoggingLevel.DEBUG, 'Premium is HIGH, checking policy density');
            if (criteria.policyDensity == HIGH || criteria.policyDensity == MODERATE) {
                System.debug(LoggingLevel.DEBUG, 'Policy Density matches Diamond criteria, returning Diamond tier');
                return 'Diamond';
            }
            System.debug(LoggingLevel.DEBUG, 'Policy Density is LOW, returning Platinum tier');
            return 'Platinum';
        }

        // Gold tier - Premium: Medium
        if (criteria.premium == MEDIUM) {
            System.debug(LoggingLevel.DEBUG, 'Premium is MEDIUM, returning Gold tier');
            return 'Gold';
        }

        System.debug(LoggingLevel.DEBUG, 'No specific tier criteria matched, returning Silver tier');
        return 'Silver';
    }
}
