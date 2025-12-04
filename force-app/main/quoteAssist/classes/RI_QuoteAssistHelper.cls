/**
 * @description Helper class for Quote Assist business logic
 * @author Ranjan Koirala
 * @date 2025-11-25
 */
public with sharing class RI_QuoteAssistHelper {
    // Constants
    private static final String RECORD_TYPE_PREFIX_WRITTEN = 'Written_';
    private static final String RECORD_TYPE_PREFIX_REMARKET = 'Remarket_';
    private static final String DEFAULT_STATUS = 'Not Started';
    private static final Set<String> CANCELLATION_STATUSES = new Set<String>{
        'Cancelled',
        'Pending Cancellation',
        'Flat Cancelled'
    };

    /**
     * @description Determines if a policy is a cancellation policy
     * @param policy The policy record
     * @return Boolean indicating if it's a cancellation policy
     */
    public static Boolean isCancellationPolicy(VRNA__Policy__c policy) {
        return hasWrittenRecordType(policy) && hasCancellationStatus(policy);
    }

    /**
     * @description Checks if policy has Written record type
     * @param policy The policy record
     * @return Boolean indicating if policy has Written record type
     */
    private static Boolean hasWrittenRecordType(VRNA__Policy__c policy) {
        return policy.RecordType != null &&
            String.isNotBlank(policy.RecordType.DeveloperName) &&
            policy.RecordType.DeveloperName.startsWith(RECORD_TYPE_PREFIX_WRITTEN);
    }

    /**
     * @description Checks if policy has cancellation status
     * @param policy The policy record
     * @return Boolean indicating if policy has cancellation status
     */
    private static Boolean hasCancellationStatus(VRNA__Policy__c policy) {
        return String.isNotBlank(policy.VRNA__Status__c) && CANCELLATION_STATUSES.contains(policy.VRNA__Status__c);
    }

    /**
     * @description Checks if a remarket shell exists for the policy
     * @param policy The policy record with superseded by relationship
     * @return Id of existing remarket shell, or null if none exists
     */
    public static Id getExistingRemarketShell(VRNA__Policy__c policy) {
        if (
            policy.VRNA__Superseded_By__c == null ||
            policy.VRNA__Superseded_By__r == null ||
            policy.VRNA__Superseded_By__r.RecordType == null
        ) {
            return null;
        }

        String recordTypeName = policy.VRNA__Superseded_By__r.RecordType.DeveloperName;
        if (String.isNotBlank(recordTypeName) && recordTypeName.startsWith(RECORD_TYPE_PREFIX_REMARKET)) {
            return policy.VRNA__Superseded_By__c;
        }

        return null;
    }

    /**
     * @description Creates a Quote Assist record with provided data
     * @param policyId The policy ID
     * @param quoteAssistType The type of quote assist
     * @param assigneeId The assignee ID (User or Queue)
     * @param reason The reason for quote assist
     * @param neededInDays Number of days needed
     * @param carriersRequested Semicolon-separated string of carriers requested
     * @param requestedById The user ID who requested the quote assist
     * @return Id of created Quote Assist record
     */
    @SuppressWarnings('PMD.ExcessiveParameterList')
    public static Id createQuoteAssistRecord(
        String policyId,
        String quoteAssistType,
        String assigneeId,
        String reason,
        Decimal neededInDays,
        String carriersRequested,
        String requestedById
    ) {
        validateQuoteAssistAccess();

        Quote_Assist__c quoteAssist = new Quote_Assist__c();
        quoteAssist.Policy__c = policyId;
        quoteAssist.Quote_Assist_Type__c = quoteAssistType;
        quoteAssist.OwnerId = assigneeId;
        quoteAssist.Quote_Assist_Reason__c = reason;
        quoteAssist.Needed_In_Days__c = neededInDays;
        quoteAssist.Quote_Assist_Requested_By__c = String.isNotBlank(requestedById)
            ? requestedById
            : UserInfo.getUserId();
        quoteAssist.Carriers_Requested__c = carriersRequested;
        quoteAssist.Status__c = DEFAULT_STATUS;

        insert quoteAssist;
        return quoteAssist.Id;
    }

    /**
     * @description Validates user has create access to Quote Assist records
     */
    private static void validateQuoteAssistAccess() {
        if (!Schema.sObjectType.Quote_Assist__c.isCreateable()) {
            RI_ExceptionUtils.throwAuraHandledException(
                'User does not have permission to create Quote Assist records.'
            );
        }
    }
}
