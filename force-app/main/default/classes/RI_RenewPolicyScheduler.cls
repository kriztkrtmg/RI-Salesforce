/**
 * @description Batch and Schedulable class for remarketing policies that are approaching expiration.
 * This class handles the cloning of policies for remarketing purposes based on specific criteria
 * such as days until expiration and department type.
 * @author Ranjan
 * @LastModifiedBy: Ranjan
 * @date 2025-06-02
 */
public class RI_RenewPolicyScheduler implements Database.Batchable<sObject>, Database.Stateful, Schedulable {
    private RI_RenewPolicyQueryBuilder queryBuilder;
    private RI_RenewPolicyCloningService cloningService;

    // Stateful variables to track results across batches
    private Set<Id> policiesToProcess = new Set<Id>();
    private List<PolicyProcessingResult> failedPolicies = new List<PolicyProcessingResult>();
    private Integer totalPoliciesProcessed = 0;

    /**
     * @description Constructor for RI_RenewPolicyScheduler
     */
    public RI_RenewPolicyScheduler() {
        this.queryBuilder = new RI_RenewPolicyQueryBuilder();
        this.cloningService = new RI_RenewPolicyCloningService();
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
            String query = queryBuilder.buildEligiblePoliciesQuery();
            Database.QueryLocator locator = Database.getQueryLocator(query);
            return locator;
        } catch (Exception e) {
            Logger.error(
                'RI_RenewPolicyScheduler.start() - Failed to start batch job. Error: ' +
                    e.getMessage() +
                    ', Stack Trace: ' +
                    e.getStackTraceString()
            );
            Logger.saveLog();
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
            Logger.error(
                'RI_RenewPolicyScheduler.execute() - Failed to process batch. Error: ' +
                    e.getMessage() +
                    ', Stack Trace: ' +
                    e.getStackTraceString()
            );
            Logger.saveLog();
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
            Map<Id, String> dmlFailures = cloningService.processEligiblePolicies(policies);
            trackDmlFailures(dmlFailures);
        } catch (Exception cloningException) {
            trackCloningExceptionFailures(policies, cloningException);
            throw cloningException;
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
            String policyName = getPolicyDisplayName(policy);
            failedPolicies.add(new PolicyProcessingResult(policyId, policyName, dmlFailures.get(policyId)));
        }
    }

    /**
     * @description Queries policy details for the given policy IDs
     * @param policyIds Set of policy IDs to query
     * @return Map of policy IDs to policy records
     */
    private Map<Id, VRNA__Policy__c> queryPolicyDetails(Set<Id> policyIds) {
        return new Map<Id, VRNA__Policy__c>(
            [SELECT Id, Name, VRNA__Policy_Number__c FROM VRNA__Policy__c WHERE Id IN :policyIds]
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
     * @description Tracks policies that failed during cloning due to exceptions
     * @param policies List of policies that failed
     * @param exception The exception that occurred
     */
    private void trackCloningExceptionFailures(List<VRNA__Policy__c> policies, Exception exception) {
        String errorMessage = 'Cloning service error: ' + exception.getMessage();
        for (VRNA__Policy__c policy : policies) {
            failedPolicies.add(new PolicyProcessingResult(policy.Id, policy.Name, errorMessage));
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

            // Generate report and send email
            generateAndSendReport(batchableContext.getJobId());

            Logger.saveLog();
        } catch (Exception e) {
            Logger.error(
                'RI_RenewPolicyScheduler.finish() - Error during finish. Error: ' +
                    e.getMessage() +
                    ', Stack Trace: ' +
                    e.getStackTraceString()
            );
            Logger.saveLog();
        }
    }

    /**
     * @description Generates a report on renewal shell creation and sends an email
     * @param jobId The batch job ID
     */
    private void generateAndSendReport(Id jobId) {
        RenewalShellReportGenerator reportGenerator = new RenewalShellReportGenerator(
            policiesToProcess,
            failedPolicies,
            totalPoliciesProcessed
        );
        reportGenerator.generateAndSend(jobId);
    }

    /**
     * @description Inner class to track policy processing results
     */
    private class PolicyProcessingResult {
        public Id policyId;
        public String policyName;
        public String reason;

        /**
         * @description Constructor for PolicyProcessingResult
         * @param policyId The ID of the policy
         * @param policyName The name or number of the policy
         * @param reason The reason for failure or status
         */
        public PolicyProcessingResult(Id policyId, String policyName, String reason) {
            this.policyId = policyId;
            this.policyName = policyName;
            this.reason = reason;
        }
    }

    /**
     * @description Inner class to handle renewal shell report generation and email sending
     */
    private with sharing class RenewalShellReportGenerator {
        private Set<Id> policiesToProcess;
        private List<PolicyProcessingResult> failedPolicies;
        private Integer totalPoliciesProcessed;

        /**
         * @description Constructor for RenewalShellReportGenerator
         * @param policiesToProcess Set of policy IDs that were processed
         * @param failedPolicies List of policies that failed with reasons
         * @param totalPoliciesProcessed Total number of policies processed
         */
        public RenewalShellReportGenerator(
            Set<Id> policiesToProcess,
            List<PolicyProcessingResult> failedPolicies,
            Integer totalPoliciesProcessed
        ) {
            this.policiesToProcess = policiesToProcess;
            this.failedPolicies = failedPolicies;
            this.totalPoliciesProcessed = totalPoliciesProcessed;
        }

        /**
         * @description Generates the report and sends the email
         * @param jobId The batch job ID
         */
        public void generateAndSend(Id jobId) {
            try {
                List<VRNA__Policy__c> createdRenewalShells = queryCreatedRenewalShells();
                Set<Id> successfullyCreatedPolicyIds = extractSuccessfullyCreatedPolicyIds(createdRenewalShells);
                identifyAndTrackMissingPolicies(successfullyCreatedPolicyIds);

                String emailBody = buildEmailReport(
                    totalPoliciesProcessed,
                    createdRenewalShells.size(),
                    failedPolicies
                );
                sendReportEmail(emailBody, jobId);

                Logger.info(
                    'RI_RenewPolicyScheduler.generateAndSendReport() - Report generated. ' +
                        'Total: ' +
                        totalPoliciesProcessed +
                        ', ' +
                        'Created: ' +
                        createdRenewalShells.size() +
                        ', ' +
                        'Failed: ' +
                        failedPolicies.size()
                );
            } catch (Exception e) {
                Logger.error(
                    'RI_RenewPolicyScheduler.generateAndSendReport() - Failed to generate report. Error: ' +
                        e.getMessage() +
                        ', Stack Trace: ' +
                        e.getStackTraceString()
                );
            }
        }

        /**
         * @description Queries for actually created renewal shells
         * @return List of created renewal shell policies
         */
        private List<VRNA__Policy__c> queryCreatedRenewalShells() {
            return [
                SELECT Id, Name, VRNA__Prior_Expired_Policy__c, VRNA__Status__c
                FROM VRNA__Policy__c
                WHERE
                    VRNA__Prior_Expired_Policy__c IN :policiesToProcess
                    AND VRNA__Status__c = 'Renewal Prep'
                    AND CreatedDate >= TODAY
            ];
        }

        /**
         * @description Extracts successfully created policy IDs from renewal shells
         * @param createdRenewalShells List of created renewal shells
         * @return Set of successfully created policy IDs
         */
        private Set<Id> extractSuccessfullyCreatedPolicyIds(List<VRNA__Policy__c> createdRenewalShells) {
            Set<Id> successfullyCreatedPolicyIds = new Set<Id>();
            for (VRNA__Policy__c renewalShell : createdRenewalShells) {
                successfullyCreatedPolicyIds.add(renewalShell.VRNA__Prior_Expired_Policy__c);
            }
            return successfullyCreatedPolicyIds;
        }

        /**
         * @description Identifies and tracks policies that should have been created but weren't
         * @param successfullyCreatedPolicyIds Set of policy IDs that were successfully created
         */
        private void identifyAndTrackMissingPolicies(Set<Id> successfullyCreatedPolicyIds) {
            Set<Id> missingPolicyIds = new Set<Id>(policiesToProcess);
            missingPolicyIds.removeAll(successfullyCreatedPolicyIds);

            Set<Id> failedPolicyIds = extractFailedPolicyIds();
            missingPolicyIds.removeAll(failedPolicyIds);

            if (!missingPolicyIds.isEmpty()) {
                trackMissingPolicies(missingPolicyIds);
            }
        }

        /**
         * @description Extracts policy IDs from failed policies list
         * @return Set of failed policy IDs
         */
        private Set<Id> extractFailedPolicyIds() {
            Set<Id> failedPolicyIds = new Set<Id>();
            for (PolicyProcessingResult result : failedPolicies) {
                failedPolicyIds.add(result.policyId);
            }
            return failedPolicyIds;
        }

        /**
         * @description Tracks missing policies by querying and adding them to failed list
         * @param missingPolicyIds Set of policy IDs that are missing
         */
        private void trackMissingPolicies(Set<Id> missingPolicyIds) {
            List<VRNA__Policy__c> missingPolicies = [
                SELECT Id, Name, VRNA__Policy_Number__c, VRNA__Account__r.Name
                FROM VRNA__Policy__c
                WHERE Id IN :missingPolicyIds
            ];

            for (VRNA__Policy__c policy : missingPolicies) {
                failedPolicies.add(
                    new PolicyProcessingResult(
                        policy.Id,
                        String.isNotBlank(policy.VRNA__Policy_Number__c) ? policy.VRNA__Policy_Number__c : policy.Name,
                        'Renewal shell was not created - no error was logged during processing'
                    )
                );
            }
        }

        /**
         * @description Builds the email report body
         * @param totalExpected Total number of renewal shells expected
         * @param totalCreated Total number of renewal shells actually created
         * @param failedPoliciesList List of policies that failed with reasons
         * @return String HTML email body
         */
        private String buildEmailReport(
            Integer totalExpected,
            Integer totalCreated,
            List<PolicyProcessingResult> failedPoliciesList
        ) {
            EmailReportBuilder builder = new EmailReportBuilder();
            return builder.build(totalExpected, totalCreated, failedPoliciesList);
        }

        /**
         * @description Sends the report email
         * @param emailBody The HTML email body
         * @param jobId The batch job ID
         */
        private void sendReportEmail(String emailBody, Id jobId) {
            EmailSender sender = new EmailSender();
            sender.send(emailBody, jobId);
        }
    }

    /**
     * @description Inner class to build HTML email report
     */
    private class EmailReportBuilder {
        /**
         * @description Builds the email report body
         * @param totalExpected Total number of renewal shells expected
         * @param totalCreated Total number of renewal shells actually created
         * @param failedPoliciesList List of policies that failed with reasons
         * @return String HTML email body
         */
        public String build(
            Integer totalExpected,
            Integer totalCreated,
            List<PolicyProcessingResult> failedPoliciesList
        ) {
            StringBuilder report = new StringBuilder();
            report.append('<html><body>');
            report.append('<h2>Renewal Shell Creation Report</h2>');
            report.append('<p><strong>Job Summary:</strong></p>');
            report.append('<ul>');
            report.append('<li><strong>Total Policies Processed:</strong> ').append(totalExpected).append('</li>');
            report.append('<li><strong>Renewal Shells Created:</strong> ').append(totalCreated).append('</li>');
            report.append('<li><strong>Renewal Shells Not Created:</strong> ')
                .append(failedPoliciesList.size())
                .append('</li>');
            report.append('<li><strong>Success Rate:</strong> ')
                .append(totalExpected > 0 ? String.valueOf((totalCreated * 100) / totalExpected) : '0')
                .append('%</li>');
            report.append('</ul>');

            if (!failedPoliciesList.isEmpty()) {
                appendFailedPoliciesTable(report, failedPoliciesList);
            } else {
                report.append('<p><strong>All renewal shells were created successfully!</strong></p>');
            }

            report.append('</body></html>');
            return report.toString();
        }

        /**
         * @description Appends the failed policies table to the report
         * @param report StringBuilder to append to
         * @param failedPoliciesList List of failed policies
         */
        private void appendFailedPoliciesTable(StringBuilder report, List<PolicyProcessingResult> failedPoliciesList) {
            String baseUrl = URL.getSalesforceBaseUrl().toExternalForm();
            report.append('<h3>Policies Where Renewal Shells Were Not Created:</h3>');
            report.append('<table border="1" cellpadding="5" cellspacing="0" style="border-collapse: collapse;">');
            report.append('<tr style="background-color: #f0f0f0;">');
            report.append('<th>Policy ID</th>');
            report.append('<th>Policy Name/Number</th>');
            report.append('<th>Reason</th>');
            report.append('</tr>');

            for (PolicyProcessingResult result : failedPoliciesList) {
                report.append('<tr>');
                report.append('<td><a href="')
                    .append(baseUrl)
                    .append('/')
                    .append(result.policyId)
                    .append('">')
                    .append(result.policyId)
                    .append('</a></td>');
                report.append('<td>')
                    .append(String.isNotBlank(result.policyName) ? result.policyName : 'N/A')
                    .append('</td>');
                report.append('<td>')
                    .append(String.isNotBlank(result.reason) ? result.reason : 'Unknown error')
                    .append('</td>');
                report.append('</tr>');
            }
            report.append('</table>');
        }
    }

    /**
     * @description Inner class to handle email sending
     */
    private with sharing class EmailSender {
        /**
         * @description Sends the report email
         * @param emailBody The HTML email body
         * @param jobId The batch job ID
         */
        public void send(String emailBody, Id jobId) {
            try {
                String recipientEmail = getRecipientEmail();
                Id orgWideEmailId = getOrgWideEmailAddressId();

                Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
                if (orgWideEmailId != null) {
                    email.setOrgWideEmailAddressId(orgWideEmailId);
                }

                email.setToAddresses(new List<String>{ recipientEmail });
                email.setSubject('Renewal Shell Creation Report - Job ID: ' + jobId);
                email.setHtmlBody(emailBody);
                email.setSaveAsActivity(false);

                Messaging.sendEmail(new List<Messaging.SingleEmailMessage>{ email });
                Logger.info('RI_RenewPolicyScheduler.sendReportEmail() - Report email sent to ' + recipientEmail);
            } catch (Exception e) {
                Logger.error(
                    'RI_RenewPolicyScheduler.sendReportEmail() - Failed to send email. Error: ' +
                        e.getMessage() +
                        ', Stack Trace: ' +
                        e.getStackTraceString()
                );
            }
        }

        /**
         * @description Gets the recipient email address
         * @return String recipient email
         */
        private String getRecipientEmail() {
            String recipientEmail = UserInfo.getUserEmail();

            List<User> adminUsers = [
                SELECT Email
                FROM User
                WHERE Name = 'Renegade System' AND IsActive = TRUE
                LIMIT 1
            ];
            if (!adminUsers.isEmpty() && String.isNotBlank(adminUsers[0].Email)) {
                recipientEmail = adminUsers[0].Email;
            }
            return recipientEmail;
        }

        /**
         * @description Gets the org-wide email address ID
         * @return Id org-wide email address ID or null
         */
        private Id getOrgWideEmailAddressId() {
            List<OrgWideEmailAddress> oweaList = [
                SELECT Id, Address
                FROM OrgWideEmailAddress
                WHERE Address = 'donotreply@renegadeinsurance.com' AND IsVerified = TRUE
                LIMIT 1
            ];
            return oweaList.isEmpty() ? null : oweaList[0].Id;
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
            Logger.error(
                'RI_RenewPolicyScheduler.execute(SchedulableContext) - Failed to start batch job. Error: ' +
                    e.getMessage() +
                    ', Stack Trace: ' +
                    e.getStackTraceString()
            );
            Logger.saveLog();
            throw e;
        }
    }
}
