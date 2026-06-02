/**
 * @description Periodic scanner that picks up `failed` RI_Callback__c rows
 *              whose Next_Retry_At__c has arrived and enqueues a fresh
 *              dispatcher for each. Drop-in replacement for
 *              RI_CapWebhookRetryScheduler.
 *
 *              Intended to run every 5 minutes via the Salesforce
 *              scheduler. The 1-minute floor of the dispatcher backoff
 *              means a 5-minute scan cadence is plenty.
 *
 *              Schedule from anonymous Apex (one-time, admin):
 *
 *                  System.schedule(
 *                      'CAP Callback Retry — every 5 min',
 *                      '0 0,5,10,15,20,25,30,35,40,45,50,55 * * * ?',
 *                      new RI_CallbackRetryScheduler()
 *                  );
 *
 *              The job is idempotent — multiple firings on overlapping
 *              windows are harmless because the dispatcher transitions
 *              rows out of `failed` to a terminal state (delivered /
 *              failed-again / abandoned) before the next scan picks
 *              them up.
 */
public with sharing class RI_CallbackRetryScheduler implements Schedulable {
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
        List<RI_Callback__c> due = [
            SELECT Id, Status__c, Next_Retry_At__c
            FROM RI_Callback__c
            WHERE Status__c = 'failed' AND Next_Retry_At__c != NULL AND Next_Retry_At__c <= :now
            ORDER BY Next_Retry_At__c ASC
            LIMIT :MAX_ROWS_PER_RUN
        ];
        Integer enqueued = 0;
        for (RI_Callback__c row : due) {
            RI_CallbackDispatcher.enqueue(row.Id);
            enqueued++;
        }
        return enqueued;
    }
}
