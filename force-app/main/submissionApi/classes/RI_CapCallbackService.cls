/**
 * @description Creates the Submission_Callback__c record for an outbound webhook
 *              delivery. Phase 2 of the schema-v2 rewrite WRITES the row only —
 *              actual HTTP dispatch + retry logic lands in a follow-up PR.
 *
 *              Skips the write when callbackUrl is blank (callers can opt out
 *              of webhook delivery by omitting the field).
 */
public with sharing class RI_CapCallbackService {
    /**
     * @description Records a pending delivery attempt for the given submission.
     * @param submissionId Master record on Submission__c
     * @param callbackUrl Destination URL the caller wants notified
     * @return Id of the new Submission_Callback__c, or null if skipped
     */
    public static Id schedulePending(Id submissionId, String callbackUrl) {
        if (submissionId == null || String.isBlank(callbackUrl)) {
            return null;
        }
        Submission_Callback__c cb = new Submission_Callback__c();
        cb.Submission__c = submissionId;
        cb.URL__c = callbackUrl;
        cb.Status__c = 'pending';
        cb.Attempt_Number__c = 1;
        Database.insert(cb, true);
        return cb.Id;
    }
}
