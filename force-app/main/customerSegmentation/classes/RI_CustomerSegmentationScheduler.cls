/**
 * Batch class to update customer segmentation fields on Account records.
 * Calculates average premium, policy density, cross-sell count, and lifetime value.
 */
public class RI_CustomerSegmentationScheduler implements Database.Batchable<SObject>, Database.Stateful, Schedulable {
    // Variables to store total values across all accounts for averaging
    Decimal totalRetentionYears = 0;
    Decimal totalPremiums = 0;
    Integer totalAccounts = 0;
    private static final Decimal AGENCY_COMMISSION = 0.1064;
    Set<Id> accountIds = new Set<Id>();
    Boolean isTrigger = false;
    List<Id> accountIdsToCalculate = new List<Id>();

    public RI_CustomerSegmentationScheduler(Boolean isTrigger, List<Id> accountIdsToCalculate) {
        this.isTrigger = isTrigger;
        this.accountIdsToCalculate = accountIdsToCalculate;
    }

    /**
     * Prepares the query to fetch Accounts with active policies.
     */
    public Database.QueryLocator start(Database.BatchableContext batchableContext) {
        Logger.info('Batch Start - Preparing query to retrieve Account records');

        if (isTrigger) {
            return Database.getQueryLocator(
                [
                    SELECT Id, Customer_Segmentation_Cross_Sell_Count__c
                    FROM Account
                    WHERE Id IN :accountIdsToCalculate
                ]
            );
        }

        // Query Accounts with either CL (Commercial Lines) or PL (Personal Lines) policies in force
        return Database.getQueryLocator(
            [
                SELECT Id, Customer_Segmentation_Cross_Sell_Count__c
                FROM Account
                WHERE
                    (VRNA__Total_In_Force_CL_Policies__c > 0
                    OR VRNA__Total_In_Force_PL_Policies__c > 0
                    OR VRNA__Total_In_Force_LOBs__c > 0)
                    AND RecordType.DeveloperName IN ('Individual_Account_Customer', 'Business_Account_Customer')
            ]
        );
    }

    /**
     * Processes a batch of Accounts at a time.
     */
    public void execute(Database.BatchableContext batchableContext, List<SObject> scope) {
        Logger.info('Executing batch chunk - scope size: ' + scope.size());

        Map<Id, Account> accountMap = new Map<Id, Account>((List<Account>) scope);
        accountIds = new Set<Id>(accountMap.keySet());

        // Retrieve policies marked as Cross-Sell
        Map<Id, List<VRNA__Policy__c>> crossSellPolicyMap = getCrossSellPolicies(accountMap.keySet());

        // Group active policies by Account and Policy Number
        Map<Id, List<VRNA__Policy__c>> policies = groupPoliciesByAccount(getAssociatedPolicies(accountMap.keySet()));

        // Process each account
        processAccount(accountMap, policies, crossSellPolicyMap);
    }

    /**
     * Returns all active policies for given Accounts.
     */
    private List<VRNA__Policy__c> getAssociatedPolicies(Set<Id> accountIds) {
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
                Policy_Term__c
            FROM VRNA__Policy__c
            WHERE
                VRNA__Account__c IN :accountIds
                AND RecordType.Name LIKE '%Written%'
                AND VRNA__Status__c IN ('New', 'Renewal', 'Expired', 'Pending Cancellation')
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
     */
    private Map<Id, List<VRNA__Policy__c>> getCrossSellPolicies(Set<Id> accountIds) {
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
                VRNA__Status__c
            FROM VRNA__Policy__c
            WHERE VRNA__Account__c IN :accountIds AND Cross_Sell__c = TRUE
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
     */
    private Map<Id, List<VRNA__Policy__c>> groupPoliciesByAccount(List<VRNA__Policy__c> policies) {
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
     * Processes accounts and calculates segmentation fields.
     */
    private void processAccount(
        Map<Id, Account> accountMap,
        Map<Id, List<VRNA__Policy__c>> groupedPolicies,
        Map<Id, List<VRNA__Policy__c>> crossSellPolicyMap
    ) {
        List<Account> finalAccountsToUpdate = new List<Account>();

        for (Id accountId : groupedPolicies.keySet()) {
            List<VRNA__Policy__c> policyGroups = groupedPolicies.get(accountId);
            PolicyMetrics metrics = calculatePolicyMetrics(policyGroups);

            totalRetentionYears += metrics.retentionYears;
            totalPremiums += metrics.totalPremium;
            totalAccounts++;

            Account acc = accountMap.get(accountId);
            Logger.info('account id: ' + acc.Id);
            acc.Customer_Segmentation_Annual_Premium__c = metrics.totalPremium.setScale(2);
            Logger.info('account annual premium: ' + acc.Customer_Segmentation_Annual_Premium__c);
            acc.Customer_Segmentation_Policy_Density__c = metrics.policyCount;
            Logger.info('account policy density: ' + acc.Customer_Segmentation_Policy_Density__c);
            acc.Customer_Segmentation_Cross_Sell_Count__c = crossSellPolicyMap.containsKey(accountId)
                ? crossSellPolicyMap.get(accountId).size()
                : 0;
            Logger.info('account cross sell count: ' + acc.Customer_Segmentation_Cross_Sell_Count__c);
            acc.Customer_Segmentation_Crosssell_Category__c = getCategory(
                acc.Customer_Segmentation_Cross_Sell_Count__c
            );
            Logger.info('account cross sell category: ' + acc.Customer_Segmentation_Crosssell_Category__c);
            acc.Customer_Segmentation_PolicyDensity_Cate__c = getCategory(acc.Customer_Segmentation_Policy_Density__c);
            Logger.info('account policy density category: ' + acc.Customer_Segmentation_PolicyDensity_Cate__c);
            finalAccountsToUpdate.add(acc);
        }

        if (!finalAccountsToUpdate.isEmpty()) {
            List<Database.SaveResult> results = Database.update(finalAccountsToUpdate, false);
            logResults(results);
        }
    }

    /**
     * Calculates retention years and total premium from policies.
     */
    private PolicyMetrics calculatePolicyMetrics(List<VRNA__Policy__c> policies) {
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
     */
    private Decimal calculateTotalPremium(VRNA__Policy__c policy) {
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
     */
    private Date getEarlierDate(Date earliest, Date candidate) {
        return (candidate != null && (earliest == null || candidate < earliest)) ? candidate : earliest;
    }

    /**
     * Helper to get the later of two dates.
     */
    private Date getLaterDate(Date latest, Date candidate) {
        return (candidate != null && (latest == null || candidate > latest)) ? candidate : latest;
    }

    /**
     * Class to hold policy metrics.
     */
    private class PolicyMetrics {
        public Decimal retentionYears;
        public Decimal totalPremium;
        public Integer policyCount;

        public PolicyMetrics(Decimal retentionYears, Decimal totalPremium, Integer policyCount) {
            this.retentionYears = retentionYears;
            this.totalPremium = totalPremium;
            this.policyCount = policyCount;
        }
    }

    public void finish(Database.BatchableContext batchableContext) {
        Logger.info('Batch Finish - Total Accounts Processed: ' + totalAccounts);
        Logger.saveLog();
        if (isTrigger) {
            return;
        }

        RI_CustomerSegmentationLTVScheduler batch = new RI_CustomerSegmentationLTVScheduler(
            totalAccounts,
            totalRetentionYears
        );
        Database.executeBatch(batch, 200);
    }

    private void logResults(List<Database.SaveResult> results) {
        for (Database.SaveResult res : results) {
            if (!res.isSuccess()) {
                for (Database.Error err : res.getErrors()) {
                    Logger.error('Update Error: ' + err.getMessage());
                }
            }
        }
    }

    private String getCategory(Decimal count) {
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

    // Schedulable method
    public void execute(SchedulableContext sc) {
        try {
            RI_CustomerSegmentationScheduler batch = new RI_CustomerSegmentationScheduler(false, new List<Id>());
            Database.executeBatch(batch, 200);
        } catch (Exception e) {
            Logger.error(e.getMessage());
            Logger.saveLog();
        }
    }
}
