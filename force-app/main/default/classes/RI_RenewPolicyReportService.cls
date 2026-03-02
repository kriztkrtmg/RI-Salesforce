/**
 * @description Service class for generating and sending renewal policy reports.
 * This class handles the report generation, email building, and email sending
 * for the renewal policy scheduler batch job.
 *
 * @author Ranjan
 * @date 2025-06-02
 */
public with sharing class RI_RenewPolicyReportService {
    /**
     * @description Inner class to track policy processing results
     */
    public class PolicyResult {
        /** @description The ID of the policy */
        public Id policyId { get; set; }
        /** @description The name or number of the policy */
        public String policyName { get; set; }
        /** @description The reason for failure or status */
        public String reason { get; set; }
        /** @description The type of policy (Monoline, Package Parent, or LOB) */
        public String policyType { get; set; }

        /**
         * @description Default constructor for PolicyResult
         */
        @SuppressWarnings('PMD.EmptyStatementBlock')
        public PolicyResult() {
            // Empty constructor - uses builder pattern for initialization
        }

        /**
         * @description Sets the policy ID and returns self for chaining
         * @param value The policy ID
         * @return PolicyResult this instance
         */
        public PolicyResult withPolicyId(Id value) {
            this.policyId = value;
            return this;
        }

        /**
         * @description Sets the policy name and returns self for chaining
         * @param value The policy name
         * @return PolicyResult this instance
         */
        public PolicyResult withPolicyName(String value) {
            this.policyName = value;
            return this;
        }

        /**
         * @description Sets the failure reason and returns self for chaining
         * @param value The reason
         * @return PolicyResult this instance
         */
        public PolicyResult withReason(String value) {
            this.reason = value;
            return this;
        }

        /**
         * @description Sets the policy type and returns self for chaining
         * @param value The policy type
         * @return PolicyResult this instance
         */
        public PolicyResult withPolicyType(String value) {
            this.policyType = value;
            return this;
        }
    }

    /**
     * @description Input data for report generation
     */
    public class ReportData {
        /** @description Set of policy IDs that were processed */
        public Set<Id> policiesToProcess { get; set; }
        /** @description List of policies that failed with reasons */
        public List<PolicyResult> failedPolicies { get; set; }
        /** @description Total number of policies processed */
        public Integer totalPoliciesProcessed { get; set; }
    }

    /**
     * @description Generates and sends the renewal shell creation report
     * @param reportData The report data containing processing results
     * @param jobId The batch job ID
     */
    public void generateAndSendReport(ReportData reportData, Id jobId) {
        try {
            List<VRNA__Policy__c> createdRenewalShells = queryCreatedRenewalShells(reportData.policiesToProcess);
            Set<Id> successfullyCreatedPolicyIds = extractSuccessfullyCreatedPolicyIds(createdRenewalShells);
            identifyAndTrackMissingPolicies(reportData, successfullyCreatedPolicyIds);

            String emailBody = new EmailReportBuilder().build(reportData, createdRenewalShells.size());
            new EmailSender().send(emailBody, jobId);

            logReportSummary(reportData, createdRenewalShells.size());
        } catch (Exception e) {
            Logger.error(
                'RI_RenewPolicyReportService.generateAndSendReport() - Failed to generate report. Error: ' +
                    e.getMessage() +
                    ', Stack Trace: ' +
                    e.getStackTraceString()
            );
        }
    }

    /**
     * @description Logs the report summary
     * @param reportData The report data
     * @param createdCount Number of created renewal shells
     */
    private void logReportSummary(ReportData reportData, Integer createdCount) {
        Logger.info(
            'RI_RenewPolicyReportService.generateAndSendReport() - Report generated. ' +
                'Total: ' +
                reportData.totalPoliciesProcessed +
                ', ' +
                'Created: ' +
                createdCount +
                ', ' +
                'Failed: ' +
                reportData.failedPolicies.size()
        );
    }

    /**
     * @description Queries for actually created renewal shells
     * @param policiesToProcess Set of policy IDs to check
     * @return List of created renewal shell policies
     */
    private List<VRNA__Policy__c> queryCreatedRenewalShells(Set<Id> policiesToProcess) {
        return [
            SELECT Id, Name, VRNA__Prior_Expired_Policy__c, VRNA__Status__c
            FROM VRNA__Policy__c
            WHERE
                VRNA__Prior_Expired_Policy__c IN :policiesToProcess
                AND VRNA__Status__c = 'Renewal Prep'
                AND CreatedDate >= TODAY
            WITH SYSTEM_MODE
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
     * @param reportData The report data to update
     * @param successfullyCreatedPolicyIds Set of policy IDs that were successfully created
     */
    private void identifyAndTrackMissingPolicies(ReportData reportData, Set<Id> successfullyCreatedPolicyIds) {
        Set<Id> missingPolicyIds = new Set<Id>(reportData.policiesToProcess);
        missingPolicyIds.removeAll(successfullyCreatedPolicyIds);
        missingPolicyIds.removeAll(extractFailedPolicyIds(reportData.failedPolicies));

        if (!missingPolicyIds.isEmpty()) {
            new MissingPolicyTracker().trackMissingPolicies(reportData.failedPolicies, missingPolicyIds);
        }
    }

    /**
     * @description Extracts policy IDs from failed policies list
     * @param failedPolicies List of failed policies
     * @return Set of failed policy IDs
     */
    private Set<Id> extractFailedPolicyIds(List<PolicyResult> failedPolicies) {
        Set<Id> failedPolicyIds = new Set<Id>();
        for (PolicyResult result : failedPolicies) {
            failedPolicyIds.add(result.policyId);
        }
        return failedPolicyIds;
    }

    /**
     * @description Inner class to track missing policies
     */
    private with sharing class MissingPolicyTracker {
        /**
         * @description Tracks missing policies by querying and adding them to failed list
         * @param failedPolicies List to add missing policies to
         * @param missingPolicyIds Set of policy IDs that are missing
         */
        public void trackMissingPolicies(List<PolicyResult> failedPolicies, Set<Id> missingPolicyIds) {
            List<VRNA__Policy__c> missingPolicies = queryMissingPolicies(missingPolicyIds);

            for (VRNA__Policy__c policy : missingPolicies) {
                failedPolicies.add(createMissingPolicyResult(policy));
            }
        }

        private List<VRNA__Policy__c> queryMissingPolicies(Set<Id> missingPolicyIds) {
            return [
                SELECT Id, Name, VRNA__Policy_Number__c, VRNA__Package_Type__c
                FROM VRNA__Policy__c
                WHERE Id IN :missingPolicyIds
                WITH SYSTEM_MODE
            ];
        }

        private PolicyResult createMissingPolicyResult(VRNA__Policy__c policy) {
            return new PolicyResult()
                .withPolicyId(policy.Id)
                .withPolicyName(getPolicyDisplayName(policy))
                .withReason('Renewal shell was not created - no error was logged during processing')
                .withPolicyType(getPolicyType(policy));
        }

        private String getPolicyDisplayName(VRNA__Policy__c policy) {
            return String.isNotBlank(policy.VRNA__Policy_Number__c) ? policy.VRNA__Policy_Number__c : policy.Name;
        }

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
    }

    /**
     * @description Inner class to build HTML email reports
     */
    private class EmailReportBuilder {
        /**
         * @description Builds the email report body
         * @param reportData The report data
         * @param totalCreated Total number of renewal shells created
         * @return String HTML email body
         */
        public String build(ReportData reportData, Integer totalCreated) {
            String report = buildHeader(
                reportData.totalPoliciesProcessed,
                totalCreated,
                reportData.failedPolicies.size()
            );
            report += buildBody(reportData.failedPolicies);
            report += '</body></html>';
            return report;
        }

        private String buildHeader(Integer totalExpected, Integer totalCreated, Integer failedCount) {
            String successRate = totalExpected > 0 ? String.valueOf((totalCreated * 100) / totalExpected) : '0';

            String header = '<html><body>';
            header += '<h2>Renewal Shell Creation Report</h2>';
            header += '<p><strong>Job Summary:</strong></p>';
            header += '<ul>';
            header += '<li><strong>Total Policies Processed:</strong> ' + totalExpected + '</li>';
            header += '<li><strong>Renewal Shells Created:</strong> ' + totalCreated + '</li>';
            header += '<li><strong>Renewal Shells Not Created:</strong> ' + failedCount + '</li>';
            header += '<li><strong>Success Rate:</strong> ' + successRate + '%</li>';
            header += '</ul>';
            return header;
        }

        private String buildBody(List<PolicyResult> failedPolicies) {
            if (failedPolicies.isEmpty()) {
                return '<p><strong>All renewal shells were created successfully!</strong></p>';
            }
            return new FailedPoliciesTableBuilder().build(failedPolicies);
        }
    }

    /**
     * @description Inner class to build the failed policies HTML table
     */
    private class FailedPoliciesTableBuilder {
        /**
         * @description Builds the failed policies table
         * @param failedPolicies List of failed policies
         * @return String HTML table
         */
        public String build(List<PolicyResult> failedPolicies) {
            String baseUrl = URL.getOrgDomainUrl().toExternalForm();
            String table = '<h3>Policies Where Renewal Shells Were Not Created:</h3>';
            table += '<table border="1" cellpadding="5" cellspacing="0" style="border-collapse: collapse;">';
            table += buildTableHeader();
            table += buildTableRows(failedPolicies, baseUrl);
            table += '</table>';
            return table;
        }

        private String buildTableHeader() {
            String header = '<tr style="background-color: #f0f0f0;">';
            header += '<th>Policy ID</th>';
            header += '<th>Policy Name/Number</th>';
            header += '<th>Policy Type</th>';
            header += '<th>Reason</th>';
            header += '</tr>';
            return header;
        }

        private String buildTableRows(List<PolicyResult> failedPolicies, String baseUrl) {
            String rows = '';
            for (PolicyResult result : failedPolicies) {
                rows += buildTableRow(result, baseUrl);
            }
            return rows;
        }

        private String buildTableRow(PolicyResult result, String baseUrl) {
            String row = '<tr>';
            row += '<td><a href="' + baseUrl + '/' + result.policyId + '">' + result.policyId + '</a></td>';
            row += '<td>' + (String.isNotBlank(result.policyName) ? result.policyName : 'N/A') + '</td>';
            row += '<td>' + (String.isNotBlank(result.policyType) ? result.policyType : 'Unknown') + '</td>';
            row += '<td>' + (String.isNotBlank(result.reason) ? result.reason : 'Unknown error') + '</td>';
            row += '</tr>';
            return row;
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
                Messaging.SingleEmailMessage email = buildEmail(emailBody, jobId, recipientEmail);
                Messaging.SendEmailResult[] results = Messaging.sendEmail(
                    new List<Messaging.SingleEmailMessage>{ email }
                );
                new EmailResultHandler().handleResult(results, recipientEmail);
            } catch (Exception e) {
                logEmailException(e);
            }
        }

        private Messaging.SingleEmailMessage buildEmail(String emailBody, Id jobId, String recipientEmail) {
            Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();

            Id orgWideEmailId = getOrgWideEmailAddressId();
            if (orgWideEmailId != null) {
                email.setOrgWideEmailAddressId(orgWideEmailId);
            }

            email.setToAddresses(new List<String>{ recipientEmail });
            email.setSubject('Renewal Shell Creation Report - Job ID: ' + jobId);
            email.setHtmlBody(emailBody);
            email.setSaveAsActivity(false);
            return email;
        }

        private String getRecipientEmail() {
            String recipientEmail = UserInfo.getUserEmail();

            List<User> adminUsers = [
                SELECT Email
                FROM User
                WHERE Name = 'Renegade System' AND IsActive = TRUE
                WITH SYSTEM_MODE
                LIMIT 1
            ];
            if (!adminUsers.isEmpty() && String.isNotBlank(adminUsers[0].Email)) {
                recipientEmail = adminUsers[0].Email;
            }
            return recipientEmail;
        }

        private Id getOrgWideEmailAddressId() {
            List<OrgWideEmailAddress> oweaList = [
                SELECT Id, Address
                FROM OrgWideEmailAddress
                WHERE Address = 'donotreply@renegadeinsurance.com' AND IsVerified = TRUE
                WITH SYSTEM_MODE
                LIMIT 1
            ];
            return oweaList.isEmpty() ? null : oweaList[0].Id;
        }

        private void logEmailException(Exception e) {
            Logger.error(
                'RI_RenewPolicyReportService.sendReportEmail() - Exception while sending email. Error: ' +
                    e.getMessage() +
                    ', Stack Trace: ' +
                    e.getStackTraceString()
            );
            Logger.saveLog();
        }
    }

    /**
     * @description Inner class to handle email send results
     */
    private class EmailResultHandler {
        /**
         * @description Handles the email send result
         * @param results The send results
         * @param recipientEmail The recipient email for logging
         */
        public void handleResult(Messaging.SendEmailResult[] results, String recipientEmail) {
            if (results == null || results.isEmpty()) {
                logNoResult();
                return;
            }

            Messaging.SendEmailResult result = results[0];
            if (result.isSuccess()) {
                logSuccess(recipientEmail);
            } else {
                logErrors(result.getErrors(), recipientEmail);
            }
        }

        private void logNoResult() {
            Logger.error('RI_RenewPolicyReportService.sendReportEmail() - No result returned from sendEmail()');
            Logger.saveLog();
        }

        private void logSuccess(String recipientEmail) {
            Logger.info(
                'RI_RenewPolicyReportService.sendReportEmail() - Report email sent successfully to ' + recipientEmail
            );
        }

        private void logErrors(List<Messaging.SendEmailError> errors, String recipientEmail) {
            List<String> errorMessages = new List<String>();
            for (Messaging.SendEmailError error : errors) {
                errorMessages.add(error.getStatusCode() + ': ' + error.getMessage());
            }
            String errorMsg =
                'Failed to send email to ' +
                recipientEmail +
                '. Errors: ' +
                String.join(errorMessages, '; ');
            Logger.error('RI_RenewPolicyReportService.sendReportEmail() - ' + errorMsg);
            Logger.saveLog();
        }
    }
}
