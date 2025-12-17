/**
 * @description Controller for Quote Assist functionality
 * @author Ranjan Koirala
 * @date 2025-11-25
 */
public with sharing class RI_QuoteAssistController {
    // Constants
    private static final String QUOTE_ASSIST_TYPE = 'Quote Assist';
    private static final String QUOTE_HANDOFF_TYPE = 'Quote Hand-off';
    private static final String QUOTE_ASSIST_QUEUE_DEV_NAME = 'Quote_Assist_Queue';
    private static final String DEFAULT_STATUS = 'Not Started';
    private static final Set<String> COMPLETED_STATUSES = new Set<String>{
        'Completed - Won',
        'Completed - Back to Agent',
        'Completed - Lost'
    };

    // Error Messages
    private static final String ERROR_POLICY_ACCESS = 'User does not have access to Policy records.';
    private static final String ERROR_GROUP_ACCESS = 'User does not have access to Group records.';
    private static final String ERROR_QUOTE_ASSIST_ACCESS = 'User does not have access to Quote Assist records.';
    private static final String ERROR_QUEUE_NOT_FOUND = 'Quote Assist Queue not found.';
    private static final String MSG_CONTACT_ACCOUNT_MANAGER = 'Please reach out to the account manager to update the status of the existing request.';
    private static final String MSG_CONTACT_QUOTE_ASSIST_TEAM = 'Please reach out to the quote assist team to update the status of the existing request.';

    /**
     * @description Validates user has access to Policy records
     */
    private static void validatePolicyAccess() {
        if (!Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
            RI_ExceptionUtils.throwAuraHandledException(ERROR_POLICY_ACCESS);
        }
    }

    /**
     * @description Gets policy information to determine if it's a cancellation policy
     * @param policyId The ID of the policy
     * @return PolicyWrapper containing policy details
     */
    @AuraEnabled(cacheable=true)
    public static PolicyWrapper getPolicyInfo(String policyId) {
        try {
            // Validate input
            if (String.isBlank(policyId)) {
                RI_ExceptionUtils.throwAuraHandledException('Policy ID is required.');
                return null;
            }

            validatePolicyAccess();

            // First, try to verify the record exists and is accessible
            // Query just the Id first to check record-level access
            List<VRNA__Policy__c> recordCheck = [
                SELECT Id
                FROM VRNA__Policy__c
                WHERE Id = :policyId
                LIMIT 1
            ];

            if (recordCheck.isEmpty()) {
                RI_ExceptionUtils.throwAuraHandledException(
                    'Policy not found or you do not have access to this policy.'
                );
                return null;
            }

            // Now query with all required fields using WITH SECURITY_ENFORCED
            // This will throw QueryException if user doesn't have access to any queried field
            List<VRNA__Policy__c> policies = [
                SELECT
                    Id,
                    VRNA__Status__c,
                    RecordType.DeveloperName,
                    VRNA__Account_Manager__c,
                    On_Quote_Assist__c,
                    VRNA__Superseded_By__c,
                    VRNA__Superseded_By__r.RecordType.DeveloperName
                FROM VRNA__Policy__c
                WHERE Id = :policyId
                WITH SECURITY_ENFORCED
                LIMIT 1
            ];

            if (policies.isEmpty()) {
                RI_ExceptionUtils.throwAuraHandledException(
                    'Unable to access required policy fields. Please contact your administrator.'
                );
                return null;
            }

            VRNA__Policy__c policy = policies[0];
            PolicyWrapper wrapper = new PolicyWrapper();
            wrapper.accountManagerId = policy.VRNA__Account_Manager__c;
            wrapper.isCancellationPolicy = RI_QuoteAssistHelper.isCancellationPolicy(policy);
            wrapper.isOnQuoteAssist = policy.On_Quote_Assist__c == true;

            // Check for existing remarket shell
            Id existingRemarketShellId = RI_QuoteAssistHelper.getExistingRemarketShell(policy);
            if (existingRemarketShellId != null) {
                wrapper.existingRemarketShellId = existingRemarketShellId;
            }

            // If policy is on Quote Assist, get the existing Quote Assist type
            if (wrapper.isOnQuoteAssist) {
                validateQuoteAssistAccess();
                Quote_Assist__c existingQuoteAssist = queryIncompleteQuoteAssist(policyId);
                if (existingQuoteAssist != null) {
                    wrapper.existingQuoteAssistType = existingQuoteAssist.Quote_Assist_Type__c;
                }
            }

            return wrapper;
        } catch (System.QueryException qe) {
            // Handle field-level security violations
            RI_ExceptionUtils.throwAuraHandledException(
                'Unable to access policy information due to field-level security restrictions. Please contact your administrator.'
            );
            return null;
        } catch (Exception e) {
            RI_ExceptionUtils.throwAuraHandledException('Error retrieving policy information: ' + e.getMessage());
            return null;
        }
    }

    /**
     * @description Gets or creates a remarket shell for cancellation policies
     * @param policyId The ID of the policy
     * @return The ID of the remarket shell (existing or newly created)
     */
    @AuraEnabled
    public static String getOrCreateRemarketShell(String policyId) {
        try {
            validatePolicyAccess();

            // Use WITH SECURITY_ENFORCED to handle field-level security
            List<VRNA__Policy__c> policies = [
                SELECT Id, VRNA__Superseded_By__c, VRNA__Superseded_By__r.RecordType.DeveloperName
                FROM VRNA__Policy__c
                WHERE Id = :policyId
                WITH SECURITY_ENFORCED
                LIMIT 1
            ];

            if (policies.isEmpty()) {
                RI_ExceptionUtils.throwAuraHandledException(
                    'Policy not found or you do not have access to this policy.'
                );
                return null; // Unreachable, but required by compiler
            }

            VRNA__Policy__c policy = policies[0];
            Id existingShellId = RI_QuoteAssistHelper.getExistingRemarketShell(policy);
            if (existingShellId != null) {
                return existingShellId;
            }

            return RI_RemarketController.createRemarketingShell(policyId);
        } catch (System.QueryException qe) {
            // Handle field-level security or sharing rule violations
            RI_ExceptionUtils.throwAuraHandledException(
                'Unable to access policy information. Please ensure you have access to all required fields and the policy record.'
            );
            return null; // Unreachable, but required by compiler
        } catch (Exception e) {
            RI_ExceptionUtils.throwAuraHandledException('Error getting or creating remarket shell: ' + e.getMessage());
            return null; // Unreachable, but required by compiler
        }
    }

    /**
     * @description Gets the Quote Assist Queue ID
     * @return The ID of the Quote Assist Queue
     */
    @AuraEnabled(cacheable=true)
    public static String getQuoteAssistQueueId() {
        try {
            validateGroupAccess();
            Group queue = queryQuoteAssistQueue();

            if (queue == null) {
                RI_ExceptionUtils.throwAuraHandledException(ERROR_QUEUE_NOT_FOUND);
                return null; // Unreachable, but required by compiler
            }

            return queue.Id;
        } catch (Exception e) {
            RI_ExceptionUtils.throwAuraHandledException('Error retrieving Quote Assist Queue: ' + e.getMessage());
            return null; // Unreachable, but required by compiler
        }
    }

    /**
     * @description Validates user has access to Group records
     */
    private static void validateGroupAccess() {
        if (!Schema.sObjectType.Group.isAccessible()) {
            RI_ExceptionUtils.throwAuraHandledException(ERROR_GROUP_ACCESS);
        }
    }

    /**
     * @description Queries for Quote Assist Queue
     * @return Group The queue record or null if not found
     */
    private static Group queryQuoteAssistQueue() {
        List<Group> queues = [
            SELECT Id
            FROM Group
            WHERE DeveloperName = :QUOTE_ASSIST_QUEUE_DEV_NAME AND Type = 'Queue'
            LIMIT 1
        ];
        return queues.isEmpty() ? null : queues[0];
    }

    /**
     * @description Creates a Quote Assist record
     * @param quoteAssistData Map containing Quote Assist data
     * @return The ID of the created Quote Assist record
     */
    @AuraEnabled
    public static String createQuoteAssist(Map<String, Object> quoteAssistData) {
        try {
            QuoteAssistData data = extractQuoteAssistData(quoteAssistData);

            // Validate no duplicate incomplete quote assist of same type exists
            validateNoDuplicateIncompleteQuoteAssist(data.policyId, data.quoteAssistType);

            return RI_QuoteAssistHelper.createQuoteAssistRecord(
                data.policyId,
                data.quoteAssistType,
                data.assigneeId,
                data.reason,
                data.neededInDays,
                data.carriersRequested,
                data.requestedById
            );
        } catch (Exception e) {
            RI_ExceptionUtils.throwAuraHandledException('Error creating Quote Assist: ' + e.getMessage());
            return null; // Unreachable, but required by compiler
        }
    }

    /**
     * @description Validates that no incomplete Quote Assist exists for the policy (irrespective of type)
     * @param policyId The policy ID
     * @param quoteAssistType The quote assist type (used for error messaging only)
     * @throws AuraHandledException if an incomplete quote assist exists
     */
    private static void validateNoDuplicateIncompleteQuoteAssist(String policyId, String quoteAssistType) {
        if (String.isBlank(policyId)) {
            return; // Skip validation if required data is missing
        }

        validateQuoteAssistAccess();

        Quote_Assist__c existingQuoteAssist = queryIncompleteQuoteAssist(policyId);
        if (existingQuoteAssist != null) {
            throwDuplicateQuoteAssistException(existingQuoteAssist, quoteAssistType);
        }
    }

    /**
     * @description Validates user has access to Quote Assist records
     */
    private static void validateQuoteAssistAccess() {
        if (!Schema.sObjectType.Quote_Assist__c.isAccessible()) {
            RI_ExceptionUtils.throwAuraHandledException(ERROR_QUOTE_ASSIST_ACCESS);
        }
    }

    /**
     * @description Queries for incomplete quote assist (irrespective of type)
     * @param policyId The policy ID
     * @return Quote_Assist__c The existing quote assist or null
     */
    private static Quote_Assist__c queryIncompleteQuoteAssist(String policyId) {
        QuoteAssistQueryHelper helper = new QuoteAssistQueryHelper();
        return helper.queryIncompleteQuoteAssist(policyId);
    }

    /**
     * @description Inner class for Quote Assist queries without sharing
     * This is needed because Quote Assist object is now private
     */
    private without sharing class QuoteAssistQueryHelper {
        /**
         * @description Queries for incomplete quote assist (irrespective of type)
         * @param policyId The policy ID
         * @return Quote_Assist__c The existing quote assist or null
         */
        @SuppressWarnings('PMD.ApexCRUDViolation')
        private Quote_Assist__c queryIncompleteQuoteAssist(String policyId) {
            List<Quote_Assist__c> existingQuoteAssists = [
                SELECT Id, Name, Status__c, Quote_Assist_Type__c
                FROM Quote_Assist__c
                WHERE Policy__c = :policyId AND Status__c NOT IN :RI_QuoteAssistController.COMPLETED_STATUSES
                LIMIT 1
            ];
            return existingQuoteAssists.isEmpty() ? null : existingQuoteAssists[0];
        }
    }

    /**
     * @description Throws exception for duplicate quote assist
     * @param existingQuoteAssist The existing quote assist record
     * @param quoteAssistType The quote assist type (used for fallback if existing record type is blank)
     */
    private static void throwDuplicateQuoteAssistException(
        Quote_Assist__c existingQuoteAssist,
        String quoteAssistType
    ) {
        String existingStatus = String.isNotBlank(existingQuoteAssist.Status__c)
            ? existingQuoteAssist.Status__c
            : DEFAULT_STATUS;

        String existingType = String.isNotBlank(existingQuoteAssist.Quote_Assist_Type__c)
            ? existingQuoteAssist.Quote_Assist_Type__c
            : (String.isNotBlank(quoteAssistType) ? quoteAssistType : 'Unknown');

        String contactMessage = (existingType == QUOTE_HANDOFF_TYPE)
            ? MSG_CONTACT_ACCOUNT_MANAGER
            : MSG_CONTACT_QUOTE_ASSIST_TEAM;

        String errorMessage = String.format(
            'A Quote Assist request of type "{0}" already exists for this policy with status "{1}". {2}',
            new List<String>{ existingType, existingStatus, contactMessage }
        );

        RI_ExceptionUtils.throwAuraHandledException(errorMessage);
    }

    /**
     * @description Extracts and converts Quote Assist data from map
     * @param quoteAssistData Map containing Quote Assist data
     * @return QuoteAssistData Extracted data object
     */
    private static QuoteAssistData extractQuoteAssistData(Map<String, Object> quoteAssistData) {
        QuoteAssistData data = new QuoteAssistData();
        data.policyId = (String) quoteAssistData.get('policyId');
        data.quoteAssistType = (String) quoteAssistData.get('quoteAssistType');
        data.assigneeId = (String) quoteAssistData.get('assigneeId');
        data.reason = (String) quoteAssistData.get('reason');

        Object neededInDaysValue = quoteAssistData.get('neededInDays');
        data.neededInDays = neededInDaysValue != null ? Decimal.valueOf(String.valueOf(neededInDaysValue)) : null;

        data.carriersRequested = (String) quoteAssistData.get('carriersRequested');
        data.requestedById = (String) quoteAssistData.get('requestedById');
        return data;
    }

    /**
     * @description Internal data class for Quote Assist creation
     */
    private class QuoteAssistData {
        String policyId;
        String quoteAssistType;
        String assigneeId;
        String reason;
        Decimal neededInDays;
        String carriersRequested;
        String requestedById;
    }

    /**
     * @description Wrapper class for policy information
     */
    public class PolicyWrapper {
        @AuraEnabled
        public String accountManagerId;
        @AuraEnabled
        public Boolean isCancellationPolicy;
        @AuraEnabled
        public Boolean isOnQuoteAssist;
        @AuraEnabled
        public String existingQuoteAssistType;
        @AuraEnabled
        public String existingRemarketShellId;
    }
}
