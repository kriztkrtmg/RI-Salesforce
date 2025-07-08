/**
 * @author: @Kishan Ghimire
 * @date: 2025-06-02
 * @description This scheduler is used to process the renewal summaries for the policies.
 * This scheduler should be run after RI_PolicySummaryDailyScheduler completes (3-4 hours later).
 */
public with sharing class RI_RenewalSummaryDailyScheduler implements Schedulable {
    private static final String TRANSACTION_CODE_RWL = 'RWL';
    private static final String TRANSACTION_CODE_RWQ = 'RWQ';
    private static final String STATUS_UPDATE = 'Update';
    private static final String STATUS_INSERT = 'Insert';
    private static final String CLASS_NAME = 'RI_RenewalSummaryDailyScheduler';
    private static final Integer BATCH_SIZE = 5;

    /**
     * @description Execute method that runs when the scheduler is triggered.
     * Queries policies based on specified criteria and processes them using RI_RenewalSummaryScheduler.
     * @param sc The SchedulableContext
     */
    public void execute(SchedulableContext sc) {
        Logger.info(CLASS_NAME + '-Starting renewal summary generation scheduler');
        try {
            // Calculate the datetime for 30 hours ago
            Datetime last30Hours = Datetime.now().addHours(-30);
            Logger.debug(CLASS_NAME + '-Processing policies updated since: ' + last30Hours);

            // Query for policies that meet the criteria
            List<VRNA__Policy__c> policiesToProcess = getPoliciesToProcess(last30Hours);

            if (policiesToProcess != null && !policiesToProcess.isEmpty()) {
                processRenewalSummaries(policiesToProcess);
            } else {
                Logger.info(CLASS_NAME + '-No policies found matching the criteria for renewal summary generation');
            }
        } catch (Exception e) {
            Logger.error(
                CLASS_NAME + '-Error in renewal summary generation: ' + e.getMessage() + '\n' + e.getStackTraceString()
            );
        } finally {
            Logger.saveLog();
        }
    }

    /**
     * @description Queries policies that meet the specified criteria for processing.
     * @param last30Hours The datetime threshold for filtering policies
     * @return List<VRNA__Policy__c> List of policies to process
     */
    private List<VRNA__Policy__c> getPoliciesToProcess(Datetime last30Hours) {
        if (
            !Schema.sObjectType.VRNA__Policy__c.isAccessible() ||
            !Schema.sObjectType.VRNA__Policy_Download_Detail__c.isAccessible()
        ) {
            return new List<VRNA__Policy__c>();
        }
        return [
            SELECT Id, VRNA__Prior_Expired_Policy__c
            FROM VRNA__Policy__c
            WHERE
                Id IN (
                    SELECT VRNA__System_Policy__c
                    FROM VRNA__Policy_Download_Detail__c
                    WHERE
                        VRNA__Transaction_Code__c IN (:TRANSACTION_CODE_RWL, :TRANSACTION_CODE_RWQ)
                        AND VRNA__Status__c IN (:STATUS_UPDATE, :STATUS_INSERT)
                        AND CreatedDate >= :last30Hours
                )
                AND VRNA__Prior_Expired_Policy__c != NULL
        ];
    }

    /**
     * @description Processes the list of policies by generating renewal and comparison summaries.
     * @param policiesToProcess List of policies to process
     */
    private void processRenewalSummaries(List<VRNA__Policy__c> policiesToProcess) {
        // Create a set of policy IDs
        Set<Id> policyIds = new Map<Id, VRNA__Policy__c>(policiesToProcess).keySet();
        Logger.info(CLASS_NAME + '-Found ' + policyIds.size() + ' policies to process for renewal summaries');

        if (!policyIds.isEmpty()) {
            // Process renewal summaries
            processRenewalBatch(policyIds, 'COMPARE');

            // Process comparison summaries(Commenting this for now)
            // processRenewalBatch(policyIds, 'COMPARE');
        }
    }

    /**
     * @description Processes a batch of policies using the RI_RenewalSummaryScheduler.
     * @param policyIds Set of policy IDs to process
     * @param summaryType Type of summary to generate (RENEWAL or COMPARE)
     */
    private void processRenewalBatch(Set<Id> policyIds, String summaryType) {
        RI_RenewalSummaryScheduler scheduler = new RI_RenewalSummaryScheduler(policyIds, summaryType);
        Database.executeBatch(scheduler, BATCH_SIZE);
        Logger.info(
            CLASS_NAME +
                '-Started batch processing for ' +
                policyIds.size() +
                ' policies with summary type: ' +
                summaryType
        );
    }
}
