/**
 * @description Periodic scanner that picks up `failed` Submission_Callback__c
 *              rows whose Next_Retry_At__c has arrived and enqueues a fresh
 *              dispatcher for each. Intended to run every 5 minutes via the
 *              Salesforce scheduler; the 1-minute floor of the dispatcher
 *              backoff means a 5-minute scan cadence is plenty.
 *
 *              Schedule from anonymous Apex (one-time, admin) using a
 *              cron expression that fires every 5 minutes (see the
 *              webhook receiver guide for the exact System.schedule call —
 *              not inlined here because cron syntax contains a sequence
 *              that conflicts with block comments).
 *
 *              The job is idempotent — multiple firings on overlapping windows
 *              are harmless because the dispatcher first flips status to
 *              `in_flight`, taking the row out of the `failed` query.
 */
public with sharing class RI_CapWebhookRetryScheduler implements Schedulable {
    /** @description Hard cap on rows per run so a backlog can't trip async limits. */
    @TestVisible
    private static final Integer MAX_ROWS_PER_RUN = 50;

    public void execute(SchedulableContext ctx) {
        runOnce();
    }

    /**
     * @description Public so tests / runbooks can invoke a single sweep
     *              without going through the scheduler. Returns the number
     *              of rows it enqueued for retry.
     */
    public static Integer runOnce() {
        Datetime now = Datetime.now();
        List<Submission_Callback__c> due = [
            SELECT Id, Status__c, Next_Retry_At__c
            FROM Submission_Callback__c
            WHERE Status__c = 'failed' AND Next_Retry_At__c != NULL AND Next_Retry_At__c <= :now
            ORDER BY Next_Retry_At__c ASC
            LIMIT :MAX_ROWS_PER_RUN
        ];
        Integer enqueued = 0;
        for (Submission_Callback__c row : due) {
            RI_CapWebhookDispatcher.enqueue(row.Id);
            enqueued++;
        }
        return enqueued;
    }
}
