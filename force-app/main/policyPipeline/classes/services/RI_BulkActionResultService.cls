/**
 * @description       : Service class for handling bulk action result processing
 * @author            : Kishan
 * @group             : Policy Pipeline
 * @last modified on  : 09-24-2025
 * @last modified by  : Kishan
 **/

public without sharing class RI_BulkActionResultService {
    /**
     * @description Wrapper class to hold processing context data
     */
    public class ProcessingContext {
        public RI_PortalEmailService.PortalEmailData emailData;
        public Map<Id, VRNA__Policy__c> policyMap;
        public Map<Id, RI_PolicyResult> policyResults;
        public RI_BulkActionResult result;

        /**
         * @description Default constructor for ProcessingContext
         */
        public ProcessingContext() {
            // Default constructor - use builder pattern to set values
            // Initialize collections to prevent null pointer exceptions
            this.policyResults = new Map<Id, RI_PolicyResult>();
        }

        /**
         * @description Builder method to set email data
         * @param emailData PortalEmailData containing email-related information
         * @return ProcessingContext instance for method chaining
         */
        public ProcessingContext withEmailData(RI_PortalEmailService.PortalEmailData emailData) {
            this.emailData = emailData;
            return this;
        }

        /**
         * @description Builder method to set policy map
         * @param policyMap Map of policy ID to policy record
         * @return ProcessingContext instance for method chaining
         */
        public ProcessingContext withPolicyMap(Map<Id, VRNA__Policy__c> policyMap) {
            this.policyMap = policyMap;
            return this;
        }

        /**
         * @description Builder method to set policy results
         * @param policyResults Map of policy ID to policy result
         * @return ProcessingContext instance for method chaining
         */
        public ProcessingContext withPolicyResults(Map<Id, RI_PolicyResult> policyResults) {
            this.policyResults = policyResults;
            return this;
        }

        /**
         * @description Builder method to set result
         * @param result RI_BulkActionResult to update
         * @return ProcessingContext instance for method chaining
         */
        public ProcessingContext withResult(RI_BulkActionResult result) {
            this.result = result;
            return this;
        }
    }

    /**
     * @description Gets policy details for result tracking
     * @param policyIds List of policy IDs
     * @return Map of policy ID to policy record
     */
    public static Map<Id, VRNA__Policy__c> getPolicyDetails(List<String> policyIds) {
        List<Id> policyIdList = new List<Id>();
        for (String policyId : policyIds) {
            try {
                policyIdList.add(Id.valueOf(policyId));
            } catch (Exception e) {
                throw new AuraHandledException('Invalid policy ID: ' + policyId);
            }
        }

        List<VRNA__Policy__c> policies;
        if (Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
            policies = [
                SELECT Id, Name, VRNA__Account__c, VRNA__Account__r.Name
                FROM VRNA__Policy__c
                WHERE Id IN :policyIdList
            ];
        } else {
            throw new AuraHandledException('Insufficient permissions to access Policy records');
        }

        Map<Id, VRNA__Policy__c> policyMap = new Map<Id, VRNA__Policy__c>();
        for (VRNA__Policy__c policy : policies) {
            policyMap.put(policy.Id, policy);
        }
        return policyMap;
    }

    /**
     * @description Initializes policy results map
     * @param policyMap Map of policy ID to policy record
     * @return Map of policy ID to policy result
     */
    public static Map<Id, RI_PolicyResult> initializePolicyResults(Map<Id, VRNA__Policy__c> policyMap) {
        Map<Id, RI_PolicyResult> policyResults = new Map<Id, RI_PolicyResult>();
        for (VRNA__Policy__c policy : policyMap.values()) {
            RI_PolicyResult policyResult = new RI_PolicyResult(
                policy.Id,
                policy.Name,
                policy.VRNA__Account__r?.Name ?? 'Unknown Account'
            );
            policyResults.put(policy.Id, policyResult);
        }
        return policyResults;
    }

    /**
     * @description Processes email sending for all policies
     * @param context ProcessingContext containing all necessary data
     */
    public static void processEmailSending(ProcessingContext context) {
        // Process each policy individually
        for (VRNA__Policy__c policy : context.policyMap.values()) {
            Account account = findAccountForPolicy(policy, context.emailData.updatedAccounts);
            if (account != null) {
                RI_PolicyResult policyResult = context.policyResults.get(policy.Id);
                processAccountEmail(account, context, policyResult);
            } else {
                // Account not found in updated accounts (shouldn't happen, but handle gracefully)
                RI_PolicyResult policyResult = context.policyResults.get(policy.Id);
                policyResult.success = false;
                policyResult.reason = 'Account not found for processing';
                context.result.failed++;
            }
        }
    }

    /**
     * @description Finds the account for a given policy
     * @param policy Policy record
     * @param updatedAccounts List of updated accounts
     * @return Account record or null if not found
     */
    private static Account findAccountForPolicy(VRNA__Policy__c policy, List<Account> updatedAccounts) {
        for (Account acc : updatedAccounts) {
            if (acc.Id == policy.VRNA__Account__c) {
                return acc;
            }
        }
        return null;
    }

    /**
     * @description Processes email sending for a single account
     * @param acc Account record
     * @param context ProcessingContext containing all necessary data
     * @param policyResult RI_PolicyResult to update
     */
    private static void processAccountEmail(Account acc, ProcessingContext context, RI_PolicyResult policyResult) {
        if (RI_PortalEmailService.shouldSendEmail(acc, context.emailData.accountToContactMap, context.emailData)) {
            try {
                // Check if we've already processed this account for email sending
                Boolean accountAlreadyProcessed = false;
                for (Account processedAcc : context.emailData.accountsToUpdate) {
                    if (processedAcc.Id == acc.Id) {
                        accountAlreadyProcessed = true;
                        break;
                    }
                }

                // Only send email if we haven't already processed this account
                if (!accountAlreadyProcessed) {
                    Contact receiver = context.emailData.accountToContactMap.get(acc.Id);
                    context.emailData.emailsToSend.add(
                        RI_PortalEmailService.createEmailMessage(acc, receiver, context.emailData)
                    );
                    acc.Is_Insured_App_Link_Sent__c = true;
                    context.emailData.accountsToUpdate.add(acc);
                }

                // Always mark policy as successful if account has valid email
                policyResult.success = true;
                policyResult.reason = 'Portal link sent successfully';
                context.result.successful++;
            } catch (Exception e) {
                policyResult.success = false;
                policyResult.errorMessage = 'Failed to create email: ' + e.getMessage();
                policyResult.reason = 'Email creation failed';
                context.result.failed++;
            }
        } else {
            policyResult.success = false;
            policyResult.reason = RI_PortalEmailService.getFailureReason(acc, context.emailData);
            context.result.failed++;
        }
    }

    /**
     * @description Sets the final result message
     * @param result RI_BulkActionResult to update
     */
    public static void setFinalResultMessage(RI_BulkActionResult result) {
        result.success = result.failed == 0 && result.errors.isEmpty();

        if (result.message == null || result.message == '') {
            if (result.success) {
                result.message = 'Portal links sent successfully to ' + result.successful + ' policy(ies).';
            } else if (result.successful > 0) {
                result.message =
                    'Portal links sent to ' +
                    result.successful +
                    ' out of ' +
                    result.totalSelected +
                    ' selected policies. ' +
                    result.failed +
                    ' policies failed.';
            } else {
                result.message = 'Failed to send portal links to any of the selected policies.';
            }
        }
    }
}
