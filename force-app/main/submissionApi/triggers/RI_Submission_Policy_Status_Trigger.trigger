/**
 * @description Single-responsibility trigger on the per-policy join object.
 *              All logic lives in RI_SubmissionStatusSyncService —
 *              skip-flag handling, bulkification, mapping resolution, URL
 *              backtrace, and dispatch enqueue.
 */
trigger RI_Submission_Policy_Status_Trigger on RI_Submission_Policy_Status__c(after update) {
    RI_SubmissionStatusSyncService.handleAfterUpdate(Trigger.oldMap, Trigger.newMap);
}
