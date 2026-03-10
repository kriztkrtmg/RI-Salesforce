/**
 * @description Batch and Schedulable class for remarketing policies that are approaching expiration.
 * This class handles the cloning of policies for remarketing purposes based on specific criteria
 * such as days until expiration and department type.
 *
 * Key Features:
 * - Processes policies in batches for governor limit safety
 * - Tracks processing metrics across batches (Database.Stateful)
 * - Captures and reports individual policy failures
 * - Sends email notification with processing summary
 *
 * @author Ranjan
 * @LastModifiedBy: Ranjan
 * @date 2025-06-02
 */
@SuppressWarnings('PMD.CyclomaticComplexity')
public class RI_RenewPolicyScheduler implements Database.Batchable<sObject>, Database.Stateful, Schedulable {
    // Non-serializable services - use lazy initialization via getters
    private transient RI_RenewPolicyQueryBuilder queryBuilder;
    private transient RI_RenewPolicyCloningService cloningService;
    private transient RI_RenewPolicyReportService reportService;

    // Stateful variables to track results across batches
    // Initialize to null and use lazy initialization to survive serialization
    private Set<Id> policiesToProcess;
    private List<RI_RenewPolicyReportService.PolicyResult> failedPolicies;
    private Integer totalPoliciesProcessed = 0;

    /**
     * @description Constructor for RI_RenewPolicyScheduler
     */
    public RI_RenewPolicyScheduler() {
        initializeStatefulCollections();
    }

    /**
     * @description Lazy getter for QueryBuilder service
     * @return RI_RenewPolicyQueryBuilder instance
     */
    private RI_RenewPolicyQueryBuilder getQueryBuilder() {
        if (this.queryBuilder == null) {
            this.queryBuilder = new RI_RenewPolicyQueryBuilder();
        }
        return this.queryBuilder;
    }

    /**
     * @description Lazy getter for CloningService
     * @return RI_RenewPolicyCloningService instance
     */
    private RI_RenewPolicyCloningService getCloningService() {
        if (this.cloningService == null) {
            this.cloningService = new RI_RenewPolicyCloningService();
        }
        return this.cloningService;
    }

    /**
     * @description Lazy getter for ReportService
     * @return RI_RenewPolicyReportService instance
     */
    private RI_RenewPolicyReportService getReportService() {
        if (this.reportService == null) {
            this.reportService = new RI_RenewPolicyReportService();
        }
        return this.reportService;
    }

    /**
     * @description Initializes stateful collections if they are null
     * This handles cases where serialization/deserialization may null out collections
     */
    private void initializeStatefulCollections() {
        if (this.policiesToProcess == null) {
            this.policiesToProcess = new Set<Id>();
        }
        if (this.failedPolicies == null) {
            this.failedPolicies = new List<RI_RenewPolicyReportService.PolicyResult>();
        }
    }

    /**
     * @description Starts the batch process by querying eligible policies for remarketing
     * @param batchableContext The batch context
     * @return Database.QueryLocator containing the query for eligible policies
     * @throws AuraHandledException if user doesn't have access to the Policy object
     */
    public Database.QueryLocator start(Database.BatchableContext batchableContext) {
        try {
            Logger.info('RI_RenewPolicyScheduler.start() - Starting batch job. Job ID: ' + batchableContext.getJobId());
            String query = getQueryBuilder().buildEligiblePoliciesQuery();
            Database.QueryLocator locator = Database.getQueryLocator(query);
            return locator;
        } catch (Exception e) {
            logError('RI_RenewPolicyScheduler.start() - Failed to start batch job.', e);
            throw e;
        }
    }

    /**
     * @description Executes the batch process for the given policies
     * @param batchableContext The batch context
     * @param policies List of policies to process
     */
    public void execute(Database.BatchableContext batchableContext, List<VRNA__Policy__c> policies) {
        try {
            // Ensure stateful collections survive serialization
            initializeStatefulCollections();

            Logger.info(
                'RI_RenewPolicyScheduler.execute() - Processing batch. Job ID: ' +
                    batchableContext.getJobId() +
                    ', Batch size: ' +
                    policies.size()
            );

            if (policies == null || policies.isEmpty()) {
                Logger.info('RI_RenewPolicyScheduler.execute() - No policies to process in this batch');
                return;
            }

            trackPoliciesForProcessing(policies);
            processPoliciesWithFailureTracking(policies);
        } catch (Exception e) {
            logError('RI_RenewPolicyScheduler.execute() - Failed to process batch.', e);
            throw e;
        }
    }

    /**
     * @description Called when the batch job is finished
     * @param batchableContext The batch context
     */
    public void finish(Database.BatchableContext batchableContext) {
        try {
            Logger.info(
                'RI_RenewPolicyScheduler.finish() - Batch job completed. Job ID: ' + batchableContext.getJobId()
            );

            generateAndSendReport(batchableContext.getJobId());
            Logger.saveLog();
        } catch (Exception e) {
            logError('RI_RenewPolicyScheduler.finish() - Error during finish.', e);
        }
    }

    /**
     * @description Executes the schedulable job by starting the batch process
     * @param schedulableContext The schedulable context
     */
    public void execute(SchedulableContext schedulableContext) {
        try {
            Logger.info('RI_RenewPolicyScheduler.execute(SchedulableContext) - Starting scheduled batch job');
            Id jobId = Database.executeBatch(this, 20);
            Logger.info(
                'RI_RenewPolicyScheduler.execute(SchedulableContext) - Batch job started successfully. Job ID: ' + jobId
            );
        } catch (Exception e) {
            logError('RI_RenewPolicyScheduler.execute(SchedulableContext) - Failed to start batch job.', e);
            throw e;
        }
    }

    /**
     * @description Tracks policies that should have renewal shells created
     * @param policies List of policies to track
     */
    private void trackPoliciesForProcessing(List<VRNA__Policy__c> policies) {
        for (VRNA__Policy__c policy : policies) {
            policiesToProcess.add(policy.Id);
            totalPoliciesProcessed++;
        }
    }

    /**
     * @description Processes policies and tracks DML failures
     * @param policies List of policies to process
     */
    private void processPoliciesWithFailureTracking(List<VRNA__Policy__c> policies) {
        try {
            RI_RenewPolicyCloningService.CloningResult result = getCloningService().processEligiblePolicies(policies);
            trackAdditionalProcessedPolicies(result.processedPolicyIds);
            trackDmlFailures(result.failures);
        } catch (Exception cloningException) {
            trackCloningExceptionFailures(policies, cloningException);
            throw cloningException;
        }
    }

    /**
     * @description Tracks additional policy IDs that were processed (e.g., LOB children)
     * @param processedPolicyIds Set of all policy IDs that were actually processed
     */
    private void trackAdditionalProcessedPolicies(Set<Id> processedPolicyIds) {
        for (Id policyId : processedPolicyIds) {
            if (!policiesToProcess.contains(policyId)) {
                policiesToProcess.add(policyId);
                totalPoliciesProcessed++;
            }
        }
    }

    /**
     * @description Tracks individual DML failures
     * @param dmlFailures Map of policy IDs to error messages
     */
    private void trackDmlFailures(Map<Id, String> dmlFailures) {
        if (dmlFailures == null || dmlFailures.isEmpty()) {
            return;
        }

        Map<Id, VRNA__Policy__c> policyMap = queryPolicyDetails(dmlFailures.keySet());

        for (Id policyId : dmlFailures.keySet()) {
            VRNA__Policy__c policy = policyMap.get(policyId);
            failedPolicies.add(
                new RI_RenewPolicyReportService.PolicyResult()
                    .withPolicyId(policyId)
                    .withPolicyName(getPolicyDisplayName(policy))
                    .withReason(dmlFailures.get(policyId))
                    .withPolicyType(getPolicyType(policy))
            );
        }
    }

    /**
     * @description Queries policy details for the given policy IDs
     * @param policyIds Set of policy IDs to query
     * @return Map of policy IDs to policy records
     */
    private Map<Id, VRNA__Policy__c> queryPolicyDetails(Set<Id> policyIds) {
        return new Map<Id, VRNA__Policy__c>(
            [
                SELECT Id, Name, VRNA__Policy_Number__c, VRNA__Package_Type__c
                FROM VRNA__Policy__c
                WHERE Id IN :policyIds
            ]
        );
    }

    /**
     * @description Gets the display name for a policy (prefers policy number over name)
     * @param policy The policy record
     * @return String display name
     */
    private String getPolicyDisplayName(VRNA__Policy__c policy) {
        if (policy == null) {
            return 'Unknown';
        }
        return String.isNotBlank(policy.VRNA__Policy_Number__c) ? policy.VRNA__Policy_Number__c : policy.Name;
    }

    /**
     * @description Gets the policy type display name
     * @param policy The policy record
     * @return String policy type (Monoline, Package Parent, or LOB)
     */
    private String getPolicyType(VRNA__Policy__c policy) {
        if (policy == null) {
            return 'Unknown';
        }
        if (policy.VRNA__Package_Type__c == 'Package Parent') {
            return 'Package Parent';
        } else if (policy.VRNA__Package_Type__c == 'Package LOB') {
            return 'LOB';
        }
        return 'Monoline';
    }

    /**
     * @description Tracks policies that failed during cloning due to exceptions
     * @param policies List of policies that failed
     * @param ex The exception that occurred
     */
    private void trackCloningExceptionFailures(List<VRNA__Policy__c> policies, Exception ex) {
        String errorMessage = 'Cloning service error: ' + ex.getMessage();
        for (VRNA__Policy__c policy : policies) {
            failedPolicies.add(
                new RI_RenewPolicyReportService.PolicyResult()
                    .withPolicyId(policy.Id)
                    .withPolicyName(policy.Name)
                    .withReason(errorMessage)
                    .withPolicyType(getPolicyType(policy))
            );
        }
    }

    /**
     * @description Generates a report on renewal shell creation and sends an email
     * @param jobId The batch job ID
     */
    private void generateAndSendReport(Id jobId) {
        // Ensure stateful collections survive serialization
        initializeStatefulCollections();

        RI_RenewPolicyReportService.ReportData reportData = new RI_RenewPolicyReportService.ReportData();
        reportData.policiesToProcess = policiesToProcess;
        reportData.failedPolicies = failedPolicies;
        reportData.totalPoliciesProcessed = totalPoliciesProcessed;

        getReportService().generateAndSendReport(reportData, jobId);
    }

    /**
     * @description Logs an error with stack trace and saves the log
     * @param message The error message prefix
     * @param e The exception
     */
    private void logError(String message, Exception e) {
        Logger.error(message + ' Error: ' + e.getMessage() + ', Stack Trace: ' + e.getStackTraceString());
        Logger.saveLog();
    }
}
