/**
 * @description Helper class to create Quote Assist Request Note trail entries
 *              when the policy stage changes on a Quote Assist policy, and to
 *              send notifications to the requester for key status transitions.
 *              Called from the Policy AFTER_UPDATE trigger handler.
 * @author Ranjan Koirala
 * @date 2026-03-20
 */
public with sharing class RI_QuoteAssistStageChangeHelper {
    private static Set<Id> processedStageChangePolicyIds = new Set<Id>();
    private static Set<Id> processedQuoteInsertedPolicyIds = new Set<Id>();

    /**
     * @description Evaluates updated policies and creates trail notes for stage changes
     *              on policies that are currently on Quote Assist. Also triggers notifications
     *              when status changes to "New" or "Not Written (Not Sold)".
     * @param current List of updated policy records
     * @param historyMap Map of old policy records keyed by Id
     */
    public static void createStageChangeNotes(List<VRNA__Policy__c> current, Map<Id, VRNA__Policy__c> historyMap) {
        List<RI_Notes__c> notesToInsert = new List<RI_Notes__c>();
        List<Id> policyWrittenIds = new List<Id>();
        List<Id> policyNotWrittenIds = new List<Id>();
        Set<Id> eligiblePolicyIds = new Set<Id>();

        for (VRNA__Policy__c policy : current) {
            VRNA__Policy__c oldPolicy = historyMap.get(policy.Id);

            if (!isEligibleForStageChangeNote(policy, oldPolicy)) {
                continue;
            }

            processedStageChangePolicyIds.add(policy.Id);
            eligiblePolicyIds.add(policy.Id);
            collectNotificationTargets(policy, policyWrittenIds, policyNotWrittenIds);
        }

        // Query requestors and type to skip note creation when the current user is the requestor
        Map<Id, Quote_Assist__c> policyToQAMap = getQuoteAssistByPolicyIds(eligiblePolicyIds);
        Id currentUserId = UserInfo.getUserId();

        for (VRNA__Policy__c policy : current) {
            if (!eligiblePolicyIds.contains(policy.Id)) {
                continue;
            }

            Quote_Assist__c qa = policyToQAMap.get(policy.Id);
            if (qa != null && qa.Quote_Assist_Requested_By__c == currentUserId) {
                continue;
            }

            String requestType = qa != null ? qa.Quote_Assist_Type__c : null;
            VRNA__Policy__c oldPolicy = historyMap.get(policy.Id);
            notesToInsert.add(buildStageChangeNote(policy, oldPolicy, requestType));
        }

        insertNotes(notesToInsert);
        sendStageChangeNotifications(policyWrittenIds, policyNotWrittenIds);
    }

    /**
     * @description Evaluates newly inserted proposed carriers and sends notification to the
     *              Quote Assist requester when a quote is added to a policy that is on Quote Assist.
     * @param proposedCarriers List of newly inserted Proposed_Carrier__c records
     */
    public static void handleQuoteInserted(List<Proposed_Carrier__c> proposedCarriers) {
        Set<Id> policyIds = extractPolicyIds(proposedCarriers);
        if (policyIds.isEmpty()) {
            return;
        }

        List<Id> quoteAddedPolicyIds = filterQuoteAssistPolicies(policyIds);

        if (!quoteAddedPolicyIds.isEmpty()) {
            RI_QuoteAssistNotificationService.sendRequesterNotifications(
                quoteAddedPolicyIds,
                null,
                RI_QuoteAssistNotificationService.NotificationType.QUOTE_ADDED.name()
            );
        }
    }

    // =========================================================================
    // Stage change helpers
    // =========================================================================

    private static Boolean isEligibleForStageChangeNote(VRNA__Policy__c policy, VRNA__Policy__c oldPolicy) {
        return policy.On_Quote_Assist__c == true &&
            oldPolicy != null &&
            policy.VRNA__Status__c != oldPolicy.VRNA__Status__c &&
            !processedStageChangePolicyIds.contains(policy.Id);
    }

    private static Map<Id, Quote_Assist__c> getQuoteAssistByPolicyIds(Set<Id> policyIds) {
        Map<Id, Quote_Assist__c> policyToQA = new Map<Id, Quote_Assist__c>();
        if (policyIds.isEmpty()) {
            return policyToQA;
        }
        for (Quote_Assist__c qa : [
            SELECT Policy__c, Quote_Assist_Requested_By__c, Quote_Assist_Type__c
            FROM Quote_Assist__c
            WHERE Policy__c IN :policyIds AND Quote_Assist_Requested_By__c != NULL
            WITH SYSTEM_MODE
        ]) {
            policyToQA.put(qa.Policy__c, qa);
        }
        return policyToQA;
    }

    private static RI_Notes__c buildStageChangeNote(
        VRNA__Policy__c policy,
        VRNA__Policy__c oldPolicy,
        String requestType
    ) {
        String typeLabel = String.isNotBlank(requestType) ? requestType : 'Quote Assist';
        String oldStage = String.isNotBlank(oldPolicy.VRNA__Status__c) ? oldPolicy.VRNA__Status__c : 'N/A';
        return new RI_Notes__c(
            Name = typeLabel + ' Request - Updated',
            Content__c = UserInfo.getName() +
                ' changed policy stage from ' +
                oldStage +
                ' to ' +
                policy.VRNA__Status__c,
            Priority__c = 'High',
            Policy__c = policy.Id
        );
    }

    private static void insertNotes(List<RI_Notes__c> notes) {
        if (notes.isEmpty()) {
            return;
        }
        if (!Schema.sObjectType.RI_Notes__c.isCreateable()) {
            Logger.error('Quote Assist stage change note skipped: user lacks create access to RI_Notes__c');
            Logger.saveLog();
            return;
        }
        insert notes;
    }

    private static void collectNotificationTargets(
        VRNA__Policy__c policy,
        List<Id> policyWrittenIds,
        List<Id> policyNotWrittenIds
    ) {
        if (policy.VRNA__Status__c == RI_QuoteAssistNotificationService.STATUS_NEW) {
            policyWrittenIds.add(policy.Id);
        } else if (policy.VRNA__Status__c == RI_QuoteAssistNotificationService.STATUS_NOT_WRITTEN) {
            policyNotWrittenIds.add(policy.Id);
        }
    }

    private static void sendStageChangeNotifications(List<Id> policyWrittenIds, List<Id> policyNotWrittenIds) {
        if (!policyWrittenIds.isEmpty()) {
            RI_QuoteAssistNotificationService.sendRequesterNotifications(
                policyWrittenIds,
                RI_QuoteAssistNotificationService.STATUS_NEW,
                RI_QuoteAssistNotificationService.NotificationType.POLICY_WRITTEN.name()
            );
        }
        if (!policyNotWrittenIds.isEmpty()) {
            RI_QuoteAssistNotificationService.sendRequesterNotifications(
                policyNotWrittenIds,
                RI_QuoteAssistNotificationService.STATUS_NOT_WRITTEN,
                RI_QuoteAssistNotificationService.NotificationType.POLICY_NOT_WRITTEN.name()
            );
        }
    }

    // =========================================================================
    // Quote inserted helpers
    // =========================================================================

    private static Set<Id> extractPolicyIds(List<Proposed_Carrier__c> proposedCarriers) {
        Set<Id> policyIds = new Set<Id>();
        for (Proposed_Carrier__c pc : proposedCarriers) {
            if (pc.Policy__c != null) {
                policyIds.add(pc.Policy__c);
            }
        }
        return policyIds;
    }

    private static List<Id> filterQuoteAssistPolicies(Set<Id> policyIds) {
        List<Id> result = new List<Id>();
        for (VRNA__Policy__c policy : [
            SELECT Id
            FROM VRNA__Policy__c
            WHERE Id IN :policyIds AND On_Quote_Assist__c = TRUE
            WITH SYSTEM_MODE
        ]) {
            if (!processedQuoteInsertedPolicyIds.contains(policy.Id)) {
                processedQuoteInsertedPolicyIds.add(policy.Id);
                result.add(policy.Id);
            }
        }
        return result;
    }
}
