/**
 * Helper class for customer segmentation calculations and processing.
 * Contains business logic for calculating customer segmentation metrics.
 *
 * @description This class provides helper methods for calculating customer segmentation
 * metrics including annual premium, policy density, cross-sell count, and related categories.
 */
public with sharing class RI_CustomerSegmentationHelper {
    /**
     * Validates CRUD permissions for required objects
     * @description Checks if the current user has access to required objects
     * @throws SecurityException if user lacks required permissions
     */
    public static void validatePermissions() {
        if (!Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
            throw new SecurityException('Insufficient access to VRNA__Policy__c object.');
        }
    }

    /**
     * Returns all active policies for given Accounts.
     * @description Queries and returns active policies for the specified account IDs
     * @param accountIds Set of Account IDs to retrieve policies for
     * @return List<VRNA__Policy__c> List of active policies
     */
    public static List<VRNA__Policy__c> getAssociatedPolicies(Set<Id> accountIds) {
        // Validate CRUD permissions
        validatePermissions();

        return [
            SELECT
                Id,
                VRNA__Account__c,
                VRNA__Annualized_Premium__c,
                VRNA__Effective_Date__c,
                VRNA__Expiration_Date__c,
                VRNA__Date_First_Written__c,
                VRNA__Policy_Number__c,
                RecordType.Name,
                VRNA__Status__c,
                Policy_Term__c,
                Active_Policy__c
            FROM VRNA__Policy__c
            WHERE
                VRNA__Account__c IN :accountIds
                AND RecordType.Name LIKE '%Written%'
                AND Active_Policy__c = TRUE
                AND VRNA__Effective_Date__c != NULL
                AND VRNA__Expiration_Date__c != NULL
                AND VRNA__Date_First_Written__c != NULL
                AND VRNA__Policy_Number__c != NULL
                AND VRNA__LOBs_Parent_Policy__c = NULL
                AND CCV_Policy__c = FALSE
        ];
    }

    /**
     * Returns cross-sell policies mapped by Account Id.
     * @description Queries cross-sell policies and groups them by Account ID
     * @param accountIds Set of Account IDs to retrieve cross-sell policies for
     * @return Map<Id, List<VRNA__Policy__c>> Map of Account ID to list of cross-sell policies
     */
    public static Map<Id, List<VRNA__Policy__c>> getCrossSellPolicies(Set<Id> accountIds) {
        // Validate CRUD permissions
        validatePermissions();

        Map<Id, List<VRNA__Policy__c>> crossSellMap = new Map<Id, List<VRNA__Policy__c>>();
        List<VRNA__Policy__c> crossSellPolicies = [
            SELECT
                Id,
                VRNA__Account__c,
                VRNA__Annualized_Premium__c,
                VRNA__Effective_Date__c,
                VRNA__Expiration_Date__c,
                VRNA__Date_First_Written__c,
                VRNA__Policy_Number__c,
                RecordType.Name,
                VRNA__Status__c,
                Active_Policy__c
            FROM VRNA__Policy__c
            WHERE VRNA__Account__c IN :accountIds AND Cross_Sell__c = TRUE AND Active_Policy__c = TRUE
        ];

        // Group cross-sell policies by account
        for (VRNA__Policy__c policy : crossSellPolicies) {
            if (!crossSellMap.containsKey(policy.VRNA__Account__c)) {
                crossSellMap.put(policy.VRNA__Account__c, new List<VRNA__Policy__c>());
            }
            crossSellMap.get(policy.VRNA__Account__c).add(policy);
        }
        return crossSellMap;
    }

    /**
     * Groups active policies by Account and then by Policy Number.
     * @description Groups a list of policies by their associated Account ID
     * @param policies List of policies to group
     * @return Map<Id, List<VRNA__Policy__c>> Map of Account ID to list of policies
     */
    public static Map<Id, List<VRNA__Policy__c>> groupPoliciesByAccount(List<VRNA__Policy__c> policies) {
        Map<Id, List<VRNA__Policy__c>> accountVsPolicies = new Map<Id, List<VRNA__Policy__c>>();

        for (VRNA__Policy__c policy : policies) {
            if (!accountVsPolicies.containsKey(policy.VRNA__Account__c)) {
                accountVsPolicies.put(policy.VRNA__Account__c, new List<VRNA__Policy__c>());
            }
            accountVsPolicies.get(policy.VRNA__Account__c).add(policy);
        }
        return accountVsPolicies;
    }

    /**
     * Calculates retention years and total premium from policies.
     * @description Calculates policy metrics including retention years, total premium, and policy count
     * @param policies List of policies to calculate metrics for
     * @return PolicyMetrics Object containing calculated metrics
     */
    public static PolicyMetrics calculatePolicyMetrics(List<VRNA__Policy__c> policies) {
        Date earliestWritten = null;
        Date latestExpiration = null;
        Decimal totalPremium = 0;
        Integer validPolicies = 0;

        for (VRNA__Policy__c p : policies) {
            earliestWritten = getEarlierDate(earliestWritten, p.VRNA__Date_First_Written__c);
            latestExpiration = getLaterDate(latestExpiration, p.VRNA__Expiration_Date__c);

            if (p.VRNA__Annualized_Premium__c != null) {
                totalPremium += calculateTotalPremium(p);
                validPolicies++;
            }
        }

        Decimal retentionYears = (earliestWritten != null &&
            latestExpiration != null)
            ? Decimal.valueOf(earliestWritten.daysBetween(latestExpiration)) / 365
            : 0;

        return new PolicyMetrics(retentionYears, totalPremium, validPolicies);
    }

    /**
     * Helper to calculate total premium from policies.
     * @description Calculates the total premium for a policy based on its term
     * @param policy The policy to calculate premium for
     * @return Decimal The calculated total premium
     */
    private static Decimal calculateTotalPremium(VRNA__Policy__c policy) {
        if (policy.Policy_Term__c != null && policy.Policy_Term__c != '' && policy.Policy_Term__c != 'Other') {
            try {
                Integer policyTerm = Integer.valueOf(policy.Policy_Term__c);
                if (policyTerm > 0) {
                    return (policy.VRNA__Annualized_Premium__c / policyTerm) * 12;
                }
            } catch (Exception ex) {
                Logger.error('Error while parsing policy term: ' + ex.getMessage());
            }
        }
        return policy.VRNA__Annualized_Premium__c;
    }

    /**
     * Helper to get the earlier of two dates.
     * @description Returns the earlier date between two provided dates
     * @param earliest The current earliest date
     * @param candidate The candidate date to compare
     * @return Date The earlier of the two dates
     */
    private static Date getEarlierDate(Date earliest, Date candidate) {
        return (candidate != null && (earliest == null || candidate < earliest)) ? candidate : earliest;
    }

    /**
     * Helper to get the later of two dates.
     * @description Returns the later date between two provided dates
     * @param latest The current latest date
     * @param candidate The candidate date to compare
     * @return Date The later of the two dates
     */
    private static Date getLaterDate(Date latest, Date candidate) {
        return (candidate != null && (latest == null || candidate > latest)) ? candidate : latest;
    }

    /**
     * Determines category based on count value.
     * @description Returns a category string based on the provided count value
     * @param count The count value to categorize
     * @return String The category (High, Moderate, or Low)
     */
    public static String getCategory(Decimal count) {
        if (count == null) {
            return 'Moderate';
        }
        if (count >= 5) {
            return 'High';
        }
        if (count >= 3) {
            return 'Moderate';
        }
        return 'Low';
    }

    /**
     * Logs database operation results.
     * @description Logs any errors that occurred during database updates
     * @param results List of database save results to log
     */
    public static void logResults(List<Database.SaveResult> results) {
        for (Database.SaveResult res : results) {
            if (!res.isSuccess()) {
                for (Database.Error err : res.getErrors()) {
                    Logger.error('Update Error: ' + err.getMessage());
                }
            }
        }
    }

    /**
     * Class to hold policy metrics.
     * @description Inner class to store calculated policy metrics
     */
    public class PolicyMetrics {
        public Decimal retentionYears;
        public Decimal totalPremium;
        public Integer policyCount;

        /**
         * Constructor for PolicyMetrics
         * @description Initializes a PolicyMetrics object with the provided values
         * @param retentionYears The calculated retention years
         * @param totalPremium The calculated total premium
         * @param policyCount The number of valid policies
         */
        public PolicyMetrics(Decimal retentionYears, Decimal totalPremium, Integer policyCount) {
            this.retentionYears = retentionYears;
            this.totalPremium = totalPremium;
            this.policyCount = policyCount;
        }
    }
}
