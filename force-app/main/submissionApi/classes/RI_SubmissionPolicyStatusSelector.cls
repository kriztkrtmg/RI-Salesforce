/**
 * @description Selector for RI_Submission_Policy_Status__c — the per-policy
 *              join row between Submission__c and VRNA__Policy__c. All
 *              queries project the parent Submission's Callback_Name__c so
 *              callers can resolve the registered callback in one round trip.
 */
public with sharing class RI_SubmissionPolicyStatusSelector {
    /**
     * @description Bulk fetch by link ids. Projects parent Submission and
     *              parent Policy fields the sync service needs.
     */
    public static List<RI_Submission_Policy_Status__c> byIds(Set<Id> linkIds) {
        if (linkIds == null || linkIds.isEmpty()) {
            return new List<RI_Submission_Policy_Status__c>();
        }
        return [
            SELECT
                Id,
                Submission__c,
                Submission__r.Callback_Name__c,
                Submission__r.Account__c,
                Policy__c,
                Policy__r.VRNA__Status__c,
                External_Submission_Id__c,
                External_Policy_Id__c,
                Status__c
            FROM RI_Submission_Policy_Status__c
            WHERE Id IN :linkIds
        ];
    }

    /**
     * @description All rows under a given Submission envelope. Used by the
     *              GET projection and by the callback handler to assemble a
     *              full per-policy snapshot.
     */
    public static List<RI_Submission_Policy_Status__c> bySubmissionId(Id submissionId) {
        if (submissionId == null) {
            return new List<RI_Submission_Policy_Status__c>();
        }
        return [
            SELECT
                Id,
                Submission__c,
                Policy__c,
                Policy__r.VRNA__Status__c,
                External_Submission_Id__c,
                External_Policy_Id__c,
                Status__c
            FROM RI_Submission_Policy_Status__c
            WHERE Submission__c = :submissionId
            ORDER BY CreatedDate ASC
        ];
    }

    /**
     * @description Look up active link rows for a set of Policy ids. Used by
     *              RI_SubmissionStatusSyncService.recordTransition so LWC
     *              controllers can drive transitions by Policy.Id without
     *              knowing the link Id.
     */
    public static List<RI_Submission_Policy_Status__c> byPolicyIds(Set<Id> policyIds) {
        if (policyIds == null || policyIds.isEmpty()) {
            return new List<RI_Submission_Policy_Status__c>();
        }
        return [
            SELECT
                Id,
                Submission__c,
                Submission__r.Callback_Name__c,
                Policy__c,
                External_Submission_Id__c,
                External_Policy_Id__c,
                Status__c
            FROM RI_Submission_Policy_Status__c
            WHERE Policy__c IN :policyIds
        ];
    }
}
