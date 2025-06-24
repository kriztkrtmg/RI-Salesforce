/**
 * Batch class to update customer segmentation fields on Account records.
 * Calculates average premium, policy density, cross-sell count, and lifetime value.
 */
public class RI_CustomerSegmentationLTVScheduler implements Database.Batchable<SObject>, Database.Stateful {
    private Integer totalAccounts;
    private Decimal totalRetentionYears;
    private Integer totalAccountsProcessed = 0;

    private static final Decimal AGENCY_COMMISSION = 0.1064;

    // Constructor that accepts Account Ids and total retention years
    public RI_CustomerSegmentationLTVScheduler(Integer totalAccounts, Decimal totalRetentionYears) {
        this.totalAccounts = totalAccounts;
        this.totalRetentionYears = totalRetentionYears;
    }

    /**
     * Prepares the query to fetch Accounts with specified IDs.
     */
    public Database.QueryLocator start(Database.BatchableContext bc) {
        Logger.info('Batch Start - Preparing query to retrieve Account records');

        return Database.getQueryLocator(
            [
                SELECT Id, Customer_Segmentation_Annual_Premium__c, Customer_Segmentation_Life_Time_Value__c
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
     * Processes a batch of Accounts.
     */
    public void execute(Database.BatchableContext bc, List<SObject> scope) {
        Logger.info('Executing batch chunk - scope size: ' + scope.size());

        List<Account> finalAccountsToUpdate = new List<Account>();
        Decimal averageRetentionPeriod = calculateAverageRetentionPeriod();
        Logger.info('Average Retention Period: ' + averageRetentionPeriod);

        for (Account acc : (List<Account>) scope) {
            Decimal avgPremium = acc.Customer_Segmentation_Annual_Premium__c != null
                ? acc.Customer_Segmentation_Annual_Premium__c
                : 0;
            Decimal ltv = calculateLifeTimeValue(avgPremium, averageRetentionPeriod).setScale(2);

            // Only update if LTV is different
            if (acc.Customer_Segmentation_Life_Time_Value__c != ltv) {
                Logger.info('Updating LTV for Account: ' + acc.Id);
                acc.Customer_Segmentation_Life_Time_Value__c = ltv;
                Logger.info('Updated LTV: ' + acc.Customer_Segmentation_Life_Time_Value__c);
                finalAccountsToUpdate.add(acc);
            }
        }

        if (!finalAccountsToUpdate.isEmpty()) {
            List<Database.SaveResult> results = Database.update(finalAccountsToUpdate, false);
            logResults(results);
        }

        totalAccountsProcessed += scope.size();
    }

    /**
     * Logs the result of each update.
     */
    private void logResults(List<Database.SaveResult> results) {
        for (Database.SaveResult result : results) {
            if (!result.isSuccess()) {
                Logger.error('Failed to update record. Errors: ' + result.getErrors());
            }
        }
    }

    /**
     * Final step after all batches finish.
     */
    public void finish(Database.BatchableContext bc) {
        Logger.info('Batch Finish - Total Accounts Processed: ' + totalAccountsProcessed);
        Logger.saveLog();
    }

    /**
     * Calculates average retention period.
     */
    private Decimal calculateAverageRetentionPeriod() {
        if (totalAccounts == 0) {
            Logger.error('No Accounts found for specified segmentation filters');
            return 0;
        }
        return totalRetentionYears / totalAccounts;
    }

    /**
     * Calculates Lifetime Value (LTV) based on premium and retention.
     */
    private Decimal calculateLifeTimeValue(Decimal avgPremium, Decimal avgRetentionPeriod) {
        return avgPremium * avgRetentionPeriod * AGENCY_COMMISSION;
    }
}
