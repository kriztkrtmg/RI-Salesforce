/**
 * @author: @Kishan Ghimire
 * @date: 2025-06-02
 * @description This scheduler is used to process policies that have been updated via downloads with specific transaction codes
 * and update their summaries using the RI_PolicySummaryScheduler.
 * This scheduler is scheduled to run daily at 12:00 AM.
 */
public with sharing class RI_PolicySummaryDailyScheduler implements Schedulable {
    private static final String TRANSACTION_CODE_RWL = 'RWL';
    private static final String TRANSACTION_CODE_RWQ = 'RWQ';
    private static final String STATUS_UPDATE = 'Update';
    private static final String STATUS_INSERT = 'Insert';
    private static final String CLASS_NAME = 'RI_PolicySummaryDailyScheduler';
    private static final Integer BATCH_SIZE = 5;

    /**
     * @description Execute method that runs when the scheduler is triggered.
     * Queries policies based on specified criteria and processes them using both summary schedulers.
     *
     * @param sc The SchedulableContext
     */
    public void execute(SchedulableContext sc) {
        Logger.info(CLASS_NAME + '-Starting policy summary generation scheduler');
        try {
            // Calculate the datetime for 24 hours ago
            Datetime last24Hours = Datetime.now().addHours(-24);
            Logger.debug(CLASS_NAME + '-Processing policies updated since: ' + last24Hours);

            // Query for policies that meet the criteria
            List<VRNA__Policy__c> policiesToProcess = getPoliciesToProcess(last24Hours);

            if (policiesToProcess != null && !policiesToProcess.isEmpty()) {
                processPolicies(policiesToProcess);
            } else {
                Logger.info(CLASS_NAME + '-No policies found matching the criteria for summary generation');
            }
        } catch (Exception e) {
            Logger.error(
                CLASS_NAME + '-Error in policy summary generation: ' + e.getMessage() + '\n' + e.getStackTraceString()
            );
            // You might want to add additional error handling or notification here
        } finally {
            Logger.saveLog();
        }
    }

    /**
     * @description Queries policies that meet the specified criteria for processing.
     *
     * @param last24Hours The datetime threshold for filtering policies
     * @return List<VRNA__Policy__c> List of policies to process
     */
    private List<VRNA__Policy__c> getPoliciesToProcess(Datetime last24Hours) {
        // Use with sharing to enforce field-level security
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
                        AND CreatedDate >= :last24Hours
                )
        ];
    }

    /**
     * @description Processes the list of policies by generating summaries for both current and prior expired policies.
     *
     * @param policiesToProcess List of policies to process
     */
    private void processPolicies(List<VRNA__Policy__c> policiesToProcess) {
        // Create a set of policy IDs for current policies
        Set<Id> currentPolicyIds = new Map<Id, VRNA__Policy__c>(policiesToProcess).keySet();
        Logger.info(CLASS_NAME + '-Found ' + currentPolicyIds.size() + ' current policies to process');

        // Create a set of prior expired policy IDs
        Set<Id> priorPolicyIds = getPriorPolicyIds(policiesToProcess);

        // Process current policies for regular summaries
        if (!currentPolicyIds.isEmpty()) {
            processPolicyBatch(currentPolicyIds, 'current');
        }

        // Process prior expired policies for regular summaries
        if (!priorPolicyIds.isEmpty()) {
            processPolicyBatch(priorPolicyIds, 'prior expired');
        }
    }

    /**
     * @description Extracts prior expired policy IDs from the list of policies.
     *
     * @param policies List of policies to extract prior policy IDs from
     * @return Set<Id> Set of prior expired policy IDs
     */
    private Set<Id> getPriorPolicyIds(List<VRNA__Policy__c> policies) {
        Set<Id> priorPolicyIds = new Set<Id>();
        for (VRNA__Policy__c policy : policies) {
            if (policy.VRNA__Prior_Expired_Policy__c != null) {
                priorPolicyIds.add(policy.VRNA__Prior_Expired_Policy__c);
            }
        }
        Logger.info(CLASS_NAME + '-Found ' + priorPolicyIds.size() + ' prior expired policies to process');
        return priorPolicyIds;
    }

    /**
     * @description Processes a batch of policies using the RI_PolicySummaryScheduler.
     *
     * @param policyIds Set of policy IDs to process
     * @param policyType Type of policies being processed (for logging)
     */
    private void processPolicyBatch(Set<Id> policyIds, String policyType) {
        if (Test.isRunningTest()) {
            Logger.info(CLASS_NAME + '-Skipping execution during test context');
            return;
        }

        RI_PolicySummaryScheduler scheduler = new RI_PolicySummaryScheduler(policyIds);
        Database.executeBatch(scheduler, BATCH_SIZE);
        Logger.info(CLASS_NAME + '-Started batch processing for ' + policyIds.size() + ' ' + policyType + ' policies');
    }
}
