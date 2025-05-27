@SuppressWarnings('PMD.ApexCRUDViolation')
public with sharing class RI_VoiceAICallScheduler implements Schedulable {
    private static final Integer BATCH_SIZE = 10;

    public void execute(SchedulableContext sc) {
        // Query for unprocessed cancellation emails
        List<EmailMessage> emailsToProcess = [
            SELECT Id, Subject, MessageDate, RelatedToId
            FROM EmailMessage
            WHERE
                EmailTemplate.DeveloperName IN ('Cancellation_Notice', 'Final_Cancellation_Notice')
                AND Is_Webhook_Triggered__c = FALSE
                AND RelatedTo.Type = 'VRNA__Policy__c'
                AND MessageDate >= :System.Today()
            LIMIT :BATCH_SIZE
        ];

        if (!emailsToProcess.isEmpty()) {
            // Enqueue the batch processor
            System.enqueueJob(new RI_VoiceAICallQueueProcessor(emailsToProcess));
        }
    }

    // Method to schedule the job
    public static void scheduleJob() {
        // Schedule the job to run every 10 minutes
        String jobName = 'RI_VoiceAICallScheduler_' + System.now().getTime();
        String cronExp = '0 */10 * * * ?'; // Every 10 minutes

        System.schedule(jobName, cronExp, new RI_VoiceAICallScheduler());
    }
}
