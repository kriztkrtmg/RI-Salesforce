/**
 * Recursive walker that decorates a question tree with per-question validation
 * failure messages. Mirrors the structure of legacy RI_QuotingControllerHelper
 * but is typed to RI_RMQuestionWrapper to keep ratingMaster self-contained.
 *
 * Walks: top-level → followUps → formEntryMap.values() → (recursively).
 */
public with sharing class RI_RatingMasterQuestionServiceHelper {
    /**
     * Attaches errorMessage onto every question whose questionId appears in messageMap.
     * Recurses into followUps and each list inside formEntryMap. Safe on null/empty.
     */
    public static void attachValidationMessages(
        List<RI_RMQuestionWrapper> questions,
        Map<String, String> messageMap
    ) {
        if (questions == null || messageMap == null || messageMap.isEmpty()) {
            return;
        }
        for (RI_RMQuestionWrapper q : questions) {
            if (q == null) {
                continue;
            }
            if (q.questionId != null && messageMap.containsKey(q.questionId)) {
                q.validationFailedMessage = messageMap.get(q.questionId);
            }
            if (q.followUps != null) {
                attachValidationMessages(q.followUps, messageMap);
            }
            if (q.formEntryMap != null) {
                for (List<RI_RMQuestionWrapper> entry : q.formEntryMap.values()) {
                    attachValidationMessages(entry, messageMap);
                }
            }
        }
    }

    /**
     * True if any question in the tree has a non-blank validationFailedMessage.
     * Same recursion shape as attachValidationMessages.
     */
    public static Boolean hasValidationFailures(List<RI_RMQuestionWrapper> questions) {
        if (questions == null) {
            return false;
        }
        for (RI_RMQuestionWrapper q : questions) {
            if (q == null) {
                continue;
            }
            if (String.isNotBlank(q.validationFailedMessage)) {
                return true;
            }
            if (q.followUps != null && hasValidationFailures(q.followUps)) {
                return true;
            }
            if (q.formEntryMap != null) {
                for (List<RI_RMQuestionWrapper> entry : q.formEntryMap.values()) {
                    if (hasValidationFailures(entry)) {
                        return true;
                    }
                }
            }
        }
        return false;
    }

    /**
     * Builds a Map<questionId, errorMessage> from the Phoenix response list.
     * Falls back to a generic message if Phoenix returned an entry with a blank
     * errorMessage (defensive — shouldn't happen in practice).
     */
    public static Map<String, String> toMessageMap(List<RI_RMValidationFailedMessage> failures) {
        Map<String, String> out = new Map<String, String>();
        if (failures == null) {
            return out;
        }
        for (RI_RMValidationFailedMessage msg : failures) {
            if (msg == null || String.isBlank(msg.questionId)) {
                continue;
            }
            out.put(
                msg.questionId,
                String.isNotBlank(msg.errorMessage) ? msg.errorMessage : 'Invalid value.'
            );
        }
        return out;
    }
}
