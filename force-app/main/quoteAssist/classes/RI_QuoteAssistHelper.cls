/**
 * @description Helper class for Quote Assist business logic
 * @author Ranjan Koirala
 * @date 2025-11-25
 */
public with sharing class RI_QuoteAssistHelper {
    // Constants
    private static final String RECORD_TYPE_PREFIX_PROSPECTIVE = 'Prospective_';

    /**
     * @description Determines if a policy is a prospective policy (Prospective_ record type).
     *              Quote Assist is only enabled for prospective policies.
     * @param policy The policy record with RecordType populated
     * @return Boolean indicating if it's a prospective policy
     */
    public static Boolean isProspectivePolicy(VRNA__Policy__c policy) {
        return policy.RecordType != null &&
            String.isNotBlank(policy.RecordType.DeveloperName) &&
            policy.RecordType.DeveloperName.startsWith(RECORD_TYPE_PREFIX_PROSPECTIVE);
    }

    /**
     * @description Creates a Quote Assist record with provided data
     * @param data QuoteAssistData containing all fields for the new record
     * @return Id of created Quote Assist record
     */
    public static Id createQuoteAssistRecord(RI_QuoteAssistController.QuoteAssistData data) {
        validateQuoteAssistAccess();

        Quote_Assist__c quoteAssist = new Quote_Assist__c();
        quoteAssist.Policy__c = data.policyId;
        quoteAssist.Quote_Assist_Type__c = data.quoteAssistType;
        quoteAssist.OwnerId = String.isNotBlank(data.assigneeId)
            ? data.assigneeId
            : RI_QuoteAssistPipelineConstants.getQuoteAssistQueueId();
        quoteAssist.Turnaround_Date__c = data.turnaroundDate;
        quoteAssist.Quote_Assist_Requested_By__c = String.isNotBlank(data.requestedById)
            ? data.requestedById
            : UserInfo.getUserId();
        quoteAssist.Carriers_Requested__c = data.carriersRequested;

        insert quoteAssist;

        // Update Policy to indicate it's on Quote Assist and set support type
        updatePolicyQuoteAssistFields(data.policyId, true, data.quoteAssistType);

        return quoteAssist.Id;
    }

    /**
     * @description Creates an Activity Note (RI_Notes__c) on the policy for Additional Notes from the modal
     * @param policyId The policy ID
     * @param notes The additional notes content
     */
    public static void createActivityNote(String policyId, String quoteAssistType, String notes) {
        if (String.isBlank(policyId)) {
            return;
        }

        if (!Schema.sObjectType.RI_Notes__c.isCreateable()) {
            RI_ExceptionUtils.throwAuraHandledException(RI_QuoteAssistPipelineConstants.ERROR_NOTE_CREATE);
        }

        String typeLabel = String.isNotBlank(quoteAssistType) ? quoteAssistType : 'Quote Assist';

        RI_Notes__c note = new RI_Notes__c();
        note.Name = typeLabel + ' Request - Created';
        note.Content__c = String.isNotBlank(notes) ? notes : '';
        note.Policy__c = policyId;
        note.Priority__c = 'High';

        insert note;
    }

    /**
     * @description Validates user has create access to Quote Assist records
     */
    private static void validateQuoteAssistAccess() {
        if (!Schema.sObjectType.Quote_Assist__c.isCreateable()) {
            RI_ExceptionUtils.throwAuraHandledException(RI_QuoteAssistPipelineConstants.ERROR_QA_CREATE);
        }
    }

    /**
     * @description Updates the On_Quote_Assist__c and Support_Type__c fields on the Policy record
     * @param policyId The policy ID
     * @param isOnQuoteAssist Boolean value to set the flag to
     * @param quoteAssistType The type of quote assist request (e.g., 'Quote Assist', 'Referral Handoff')
     */
    private static void updatePolicyQuoteAssistFields(
        String policyId,
        Boolean isOnQuoteAssist,
        String quoteAssistType
    ) {
        if (String.isBlank(policyId)) {
            return;
        }
        if (!Schema.sObjectType.VRNA__Policy__c.isUpdateable()) {
            RI_ExceptionUtils.throwAuraHandledException(RI_QuoteAssistPipelineConstants.ERROR_POLICY_UPDATE);
        }
        VRNA__Policy__c policy = new VRNA__Policy__c(Id = policyId);
        policy.On_Quote_Assist__c = isOnQuoteAssist;
        policy.Support_Type__c = isOnQuoteAssist ? quoteAssistType : null;
        update policy;
    }
}
