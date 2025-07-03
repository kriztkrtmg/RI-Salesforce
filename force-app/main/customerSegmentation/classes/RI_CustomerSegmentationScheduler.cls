/**
 * Batch class to update customer segmentation fields on Account records.
 * Calculates average premium, policy density, cross-sell count, and lifetime value.
 *
 * @description This class implements Database.Batchable, Database.Stateful, and Schedulable interfaces
 * to process Account records and calculate customer segmentation metrics including annual premium,
 * policy density, cross-sell count, and related categories.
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

    /**
     * Validates CRUD permissions for required objects
     * @description Checks if the current user has access to required objects
     * @throws SecurityException if user lacks required permissions
     */
    public static void validatePermissions() {
        if (!Schema.sObjectType.Account.isAccessible() || !Schema.sObjectType.Account.isUpdateable()) {
            throw new SecurityException('Insufficient access to Account object.');
        }
    }

    /**
     * Constructor for RI_CustomerSegmentationScheduler
     * @description Initializes the scheduler with trigger mode and specific account IDs
     * @param isTrigger Boolean flag indicating if this is triggered execution
     * @param accountIdsToCalculate List of Account IDs to process when in trigger mode
     */
    public RI_CustomerSegmentationScheduler(Boolean isTrigger, List<Id> accountIdsToCalculate) {
        this.isTrigger = isTrigger;
        this.accountIdsToCalculate = accountIdsToCalculate;
    }

    /**
     * Prepares the query to fetch Accounts with active policies.
     * @description Returns a query locator for Account records based on execution mode
     * @param batchableContext The batchable context
     * @return Database.QueryLocator Query locator for Account records
     */
    public Database.QueryLocator start(Database.BatchableContext batchableContext) {
        Logger.info('Batch Start - Preparing query to retrieve Account records');

        // Validate CRUD permissions
        validatePermissions();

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
     * @description Executes the batch processing for a chunk of Account records
     * @param batchableContext The batchable context
     * @param scope List of SObject records to process
     */
    public void execute(Database.BatchableContext batchableContext, List<SObject> scope) {
        Logger.info('Executing batch chunk - scope size: ' + scope.size());

        Map<Id, Account> accountMap = new Map<Id, Account>((List<Account>) scope);
        accountIds = new Set<Id>(accountMap.keySet());

        // Retrieve policies marked as Cross-Sell using helper method
        Map<Id, List<VRNA__Policy__c>> crossSellPolicyMap = RI_CustomerSegmentationHelper.getCrossSellPolicies(
            accountMap.keySet()
        );

        // Group active policies by Account and Policy Number using helper method
        Map<Id, List<VRNA__Policy__c>> policies = RI_CustomerSegmentationHelper.groupPoliciesByAccount(
            RI_CustomerSegmentationHelper.getAssociatedPolicies(accountMap.keySet())
        );

        // Process each account
        processAccount(accountMap, policies, crossSellPolicyMap);
    }

    /**
     * Processes accounts and calculates segmentation fields.
     * @description Processes accounts and updates their customer segmentation fields
     * @param accountMap Map of Account records to process
     * @param groupedPolicies Map of Account ID to list of policies
     * @param crossSellPolicyMap Map of Account ID to list of cross-sell policies
     */
    private void processAccount(
        Map<Id, Account> accountMap,
        Map<Id, List<VRNA__Policy__c>> groupedPolicies,
        Map<Id, List<VRNA__Policy__c>> crossSellPolicyMap
    ) {
        List<Account> finalAccountsToUpdate = new List<Account>();

        // Process all accounts in the accountMap, not just those with active policies
        for (Id accountId : accountMap.keySet()) {
            Account acc = accountMap.get(accountId);
            Logger.info('Processing account id: ' + acc.Id);

            // Get policies for this account (empty list if no active policies)
            List<VRNA__Policy__c> policyGroups = groupedPolicies.containsKey(accountId)
                ? groupedPolicies.get(accountId)
                : new List<VRNA__Policy__c>();

            // Calculate metrics (will be zero if no active policies)
            RI_CustomerSegmentationHelper.PolicyMetrics metrics = RI_CustomerSegmentationHelper.calculatePolicyMetrics(
                policyGroups
            );

            // Only add to totals if there are active policies
            if (!policyGroups.isEmpty()) {
                totalRetentionYears += metrics.retentionYears;
                totalPremiums += metrics.totalPremium;
                totalAccounts++;
            }

            // Update account fields
            acc.Customer_Segmentation_Annual_Premium__c = metrics.totalPremium.setScale(2);
            Logger.info('account annual premium: ' + acc.Customer_Segmentation_Annual_Premium__c);
            acc.Customer_Segmentation_Policy_Density__c = metrics.policyCount;
            Logger.info('account policy density: ' + acc.Customer_Segmentation_Policy_Density__c);
            acc.Customer_Segmentation_Cross_Sell_Count__c = crossSellPolicyMap.containsKey(accountId)
                ? crossSellPolicyMap.get(accountId).size()
                : 0;
            Logger.info('account cross sell count: ' + acc.Customer_Segmentation_Cross_Sell_Count__c);
            acc.Customer_Segmentation_Crosssell_Category__c = RI_CustomerSegmentationHelper.getCategory(
                acc.Customer_Segmentation_Cross_Sell_Count__c
            );
            Logger.info('account cross sell category: ' + acc.Customer_Segmentation_Crosssell_Category__c);
            acc.Customer_Segmentation_PolicyDensity_Cate__c = RI_CustomerSegmentationHelper.getCategory(
                acc.Customer_Segmentation_Policy_Density__c
            );
            Logger.info('account policy density category: ' + acc.Customer_Segmentation_PolicyDensity_Cate__c);
            finalAccountsToUpdate.add(acc);
        }

        if (!finalAccountsToUpdate.isEmpty()) {
            // Validate CRUD permissions (already checked in validatePermissions method)
            List<Database.SaveResult> results = Database.update(finalAccountsToUpdate, false);
            RI_CustomerSegmentationHelper.logResults(results);
        }
    }

    /**
     * Batch finish method.
     * @description Called when the batch execution is complete
     * @param batchableContext The batchable context
     */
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

    /**
     * Schedulable method.
     * @description Executes the batch job when scheduled
     * @param sc The schedulable context
     */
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
