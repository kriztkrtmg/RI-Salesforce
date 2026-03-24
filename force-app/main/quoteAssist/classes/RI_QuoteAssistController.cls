/**
 * @description Controller for Quote Assist functionality
 * @author Ranjan Koirala
 * @date 2025-11-25
 */
public with sharing class RI_QuoteAssistController {
    // Constants
    private static final String QUOTE_ASSIST_QUEUE_DEV_NAME = RI_QuoteAssistPipelineConstants.QUOTE_ASSIST_QUEUE_DEV_NAME;
    private static final String FEATURE_NAME_QUOTE_ASSIST = 'Quote Assist';

    // Error Messages
    private static final String ERROR_POLICY_ACCESS = 'User does not have access to Policy records.';
    private static final String ERROR_GROUP_ACCESS = 'User does not have access to Group records.';
    private static final String ERROR_QUOTE_ASSIST_ACCESS = 'User does not have access to Quote Assist records.';
    private static final String ERROR_QUEUE_NOT_FOUND = 'Quote Assist Queue not found.';
    private static final String QUEUE_ID_PREFIX = '00G';
    private static final String MSG_REQUEST_UNCLAIMED = 'The request has not been claimed yet and is pending in the Quote Assist queue.';
    private static final String MSG_REQUEST_ASSIGNED = 'The request is currently assigned to {0}.';

    /**
     * @description Validates user has access to Policy records
     */
    private static void validatePolicyAccess() {
        if (!Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
            RI_ExceptionUtils.throwAuraHandledException(ERROR_POLICY_ACCESS);
        }
    }

    /**
     * @description Gets policy information including prospective status and existing Quote Assist details
     * @param policyId The ID of the policy
     * @return PolicyWrapper containing policy details
     */
    @AuraEnabled
    public static PolicyWrapper getPolicyInfo(String policyId) {
        try {
            // Validate input
            if (String.isBlank(policyId)) {
                RI_ExceptionUtils.throwAuraHandledException('Policy ID is required.');
                return null;
            }

            validatePolicyAccess();

            List<VRNA__Policy__c> policies = [
                SELECT
                    Id,
                    RecordType.DeveloperName,
                    On_Quote_Assist__c,
                    VRNA__Policy_Issuing_State_picklist__c,
                    VRNA__Department__c,
                    VRNA__Policy_Type__c
                FROM VRNA__Policy__c
                WHERE Id = :policyId
                WITH SYSTEM_MODE
                LIMIT 1
            ];

            if (policies.isEmpty()) {
                RI_ExceptionUtils.throwAuraHandledException(
                    'Policy not found or you do not have access to this policy.'
                );
                return null;
            }

            VRNA__Policy__c policy = policies[0];
            PolicyWrapper wrapper = new PolicyWrapper();
            wrapper.isProspectivePolicy = RI_QuoteAssistHelper.isProspectivePolicy(policy);
            wrapper.isOnQuoteAssist = policy.On_Quote_Assist__c == true;
            wrapper.policyState = policy.VRNA__Policy_Issuing_State_picklist__c;
            wrapper.departmentType = policy.VRNA__Department__c;
            wrapper.lobType = policy.VRNA__Policy_Type__c;

            // Check if Quote Assist is enabled for this policy's state, department, and LOB
            wrapper.isEnabledForState = RI_FeatureConfigService.isFeatureEnabledForState(
                FEATURE_NAME_QUOTE_ASSIST,
                wrapper.departmentType,
                wrapper.lobType,
                wrapper.policyState
            );

            // If policy already has an active Quote Assist request, get details for banner messaging
            if (wrapper.isOnQuoteAssist) {
                validateQuoteAssistAccess();
                Quote_Assist__c existingQuoteAssist = queryIncompleteQuoteAssist(policyId);
                if (existingQuoteAssist != null) {
                    wrapper.existingQuoteAssistType = existingQuoteAssist.Quote_Assist_Type__c;
                    wrapper.existingQuoteAssistOwnerName = existingQuoteAssist.Owner?.Name;
                    wrapper.isExistingQuoteAssistClaimed =
                        existingQuoteAssist.OwnerId != null &&
                        !String.valueOf(existingQuoteAssist.OwnerId).startsWith(QUEUE_ID_PREFIX);
                }
            }

            return wrapper;
        } catch (Exception e) {
            RI_ExceptionUtils.throwAuraHandledException('Error retrieving policy information: ' + e.getMessage());
            return null;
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
     * @description Gets available issuing carriers for the carrier multi-select
     * @return List of carrier options with Id and Name
     */
    @AuraEnabled(cacheable=true)
    public static List<CarrierOption> getIssuingCarriers() {
        try {
            if (!Schema.sObjectType.Account.isAccessible()) {
                RI_ExceptionUtils.throwAuraHandledException('User does not have access to Account records.');
                return null;
            }

            List<Account> carriers = [
                SELECT Id, Name
                FROM Account
                WHERE VRNA__Issuing_Carrier__c = TRUE
                WITH SYSTEM_MODE
                ORDER BY Name ASC
                LIMIT 2000
            ];

            List<CarrierOption> options = new List<CarrierOption>();
            for (Account carrier : carriers) {
                options.add(new CarrierOption(carrier.Id, carrier.Name));
            }
            return options;
        } catch (Exception e) {
            RI_ExceptionUtils.throwAuraHandledException('Error retrieving issuing carriers: ' + e.getMessage());
            return null;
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

            Id quoteAssistId = RI_QuoteAssistHelper.createQuoteAssistRecord(data);

            // Always create a high-priority Activity Note for the Quote Assist request
            RI_QuoteAssistHelper.createActivityNote(data.policyId, data.additionalNotes);

            return quoteAssistId;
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
                SELECT Id, Name, Quote_Assist_Type__c, OwnerId, Owner.Name
                FROM Quote_Assist__c
                WHERE Policy__c = :policyId AND Policy__r.On_Quote_Assist__c = TRUE
                LIMIT 1
            ];
            return existingQuoteAssists.isEmpty() ? null : existingQuoteAssists[0];
        }
    }

    /**
     * @description Throws exception for duplicate quote assist with owner-aware messaging
     * @param existingQuoteAssist The existing quote assist record (with OwnerId and Owner.Name)
     * @param quoteAssistType The quote assist type (used for fallback if existing record type is blank)
     */
    private static void throwDuplicateQuoteAssistException(
        Quote_Assist__c existingQuoteAssist,
        String quoteAssistType
    ) {
        String existingType = String.isNotBlank(existingQuoteAssist.Quote_Assist_Type__c)
            ? existingQuoteAssist.Quote_Assist_Type__c
            : (String.isNotBlank(quoteAssistType) ? quoteAssistType : 'Unknown');

        String ownerMessage;
        if (
            existingQuoteAssist.OwnerId == null ||
            String.valueOf(existingQuoteAssist.OwnerId).startsWith(QUEUE_ID_PREFIX)
        ) {
            ownerMessage = MSG_REQUEST_UNCLAIMED;
        } else {
            String ownerName = existingQuoteAssist.Owner?.Name;
            ownerMessage = String.isNotBlank(ownerName)
                ? String.format(MSG_REQUEST_ASSIGNED, new List<String>{ ownerName })
                : MSG_REQUEST_UNCLAIMED;
        }

        String errorMessage = String.format(
            'A Quote Assist request of type "{0}" already exists for this policy. {1}',
            new List<String>{ existingType, ownerMessage }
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

        String turnaroundDateStr = (String) quoteAssistData.get('turnaroundDate');
        data.turnaroundDate = String.isNotBlank(turnaroundDateStr) ? Date.valueOf(turnaroundDateStr) : null;

        data.carriersRequested = (String) quoteAssistData.get('carriersRequested');
        data.requestedById = (String) quoteAssistData.get('requestedById');
        data.additionalNotes = (String) quoteAssistData.get('additionalNotes');
        return data;
    }

    /**
     * @description Data class for Quote Assist creation
     */
    public class QuoteAssistData {
        public String policyId;
        public String quoteAssistType;
        public String assigneeId;
        public Date turnaroundDate;
        public String carriersRequested;
        public String requestedById;
        public String additionalNotes;
    }

    /**
     * @description Wrapper class for policy information
     */
    public class PolicyWrapper {
        @AuraEnabled
        public Boolean isProspectivePolicy;
        @AuraEnabled
        public Boolean isOnQuoteAssist;
        @AuraEnabled
        public Boolean isEnabledForState;
        @AuraEnabled
        public String policyState;
        @AuraEnabled
        public String departmentType;
        @AuraEnabled
        public String lobType;
        @AuraEnabled
        public String existingQuoteAssistType;
        @AuraEnabled
        public String existingQuoteAssistOwnerName;
        @AuraEnabled
        public Boolean isExistingQuoteAssistClaimed;
    }

    /**
     * @description Wrapper class for carrier select options
     */
    public class CarrierOption {
        @AuraEnabled
        public String value;
        @AuraEnabled
        public String label;

        public CarrierOption(String value, String label) {
            this.value = value;
            this.label = label;
        }
    }
}
