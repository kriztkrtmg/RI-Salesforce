/**
 * @class RI_VoiceAICallScheduler
 * @implements Schedulable
 * @description
 * Scheduled Apex class that identifies eligible cancellation-related `EmailMessage` records and
 * enqueues them for webhook processing in manageable batches.
 *
 * The class runs every 10 minutes and ensures that only unprocessed emails (Is_Webhook_Triggered__c = false)
 * are selected and queued.
 *
 * @notes
 * - Suppresses PMD's ApexCRUDViolation warning. Ensure proper FLS and CRUD handling as needed.
 * - Limits processing to a fixed batch size (`BATCH_SIZE`) to comply with platform limits and avoid overloading external APIs.
 * - Only processes `EmailMessage` records associated with `VRNA__Policy__c` records and matching specified templates.
 *
 * @see RI_VoiceAICallQueueProcessor
 * @author Ranjan
 */
public with sharing class RI_VoiceAICallScheduler implements Schedulable, Database.AllowsCallouts {
    // Max number of emails to process per scheduler run
    private static final Integer BATCH_SIZE = 10;

    /**
     * @method execute
     * @description
     * Executes the scheduled job, queries for eligible `EmailMessage` records that need webhook calls,
     * and enqueues a `Queueable` job to process them.
     *
     * @param sc SchedulableContext platform-supplied context object.
     *
     * @example
     * Will be called automatically by the scheduler or manually via scheduleJob()
     */
    public void execute(SchedulableContext sc) {
        if (!Schema.sObjectType.EmailMessage.isAccessible()) {
            return;
        }

        // Query for unprocessed cancellation emails
        List<EmailMessage> emailsToProcess = [
            SELECT Id, Subject, MessageDate, RelatedToId, Webhook_Error__c, Is_Webhook_Triggered__c
            FROM EmailMessage
            WHERE
                EmailTemplate.DeveloperName IN (
                    'Non_pay_Pending_Cancellation_Followup_A',
                    'Restore_Policy_Cancellation',
                    'Insured_Request_Cancellation_Notice',
                    'Underwriting_Cancellation_Notice',
                    'IR_Cancellation_Notice_Follow_Up',
                    'UW_Cancellation_Notice_Follow_Up',
                    'NonPayment_Cancellation_Notice',
                    'NonPayment_Cancellation_Notice_Followup',
                    'Other_Or_Blank_Cancellation_Notice_A',
                    'Insured_Request_Cancellation_Notice_A',
                    'NonPayment_Cancellation_Notice_A',
                    'Underwriting_Cancellation_Notice_A',
                    'BlankOther_Cancellation_Notice_Follow_Up',
                    'Non_Payment_Mortgagee_1_Day_Prior',
                    'Non_Payment_Mortgagee_5_Days_Prior',
                    'Non_Payment_Mortgagee_Follow_Up'
                )
                AND Is_Webhook_Triggered__c = FALSE
                AND RelatedTo.Type = 'VRNA__Policy__c'
                AND MessageDate >= :System.Today().addDays(-1)
                AND CreatedBy.Name = 'Renegade System'
            LIMIT :BATCH_SIZE
        ];

        if (!emailsToProcess.isEmpty()) {
            // Enqueue the batch processor
            System.enqueueJob(new RI_VoiceAICallQueueProcessor(emailsToProcess));
        }
    }

    /**
     * @method scheduleJob
     * @description
     * Schedules this scheduler to run every 10 minutes using a CRON expression.
     *
     * @example
     * RI_VoiceAICallScheduler.scheduleJob(); // Call this once from Anonymous Apex or Setup UI to activate
     */
    public static void scheduleJob() {
        Long timestamp = System.currentTimeMillis();
        System.schedule('RI_VoiceAICallScheduler_0_' + timestamp, '0 0 * * * ?', new RI_VoiceAICallScheduler());
        System.schedule('RI_VoiceAICallScheduler_10_' + timestamp, '0 10 * * * ?', new RI_VoiceAICallScheduler());
        System.schedule('RI_VoiceAICallScheduler_20_' + timestamp, '0 20 * * * ?', new RI_VoiceAICallScheduler());
        System.schedule('RI_VoiceAICallScheduler_30_' + timestamp, '0 30 * * * ?', new RI_VoiceAICallScheduler());
        System.schedule('RI_VoiceAICallScheduler_40_' + timestamp, '0 40 * * * ?', new RI_VoiceAICallScheduler());
        System.schedule('RI_VoiceAICallScheduler_50_' + timestamp, '0 50 * * * ?', new RI_VoiceAICallScheduler());
    }
}
