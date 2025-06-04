/**
 * @class RI_VoiceAICallQueueProcessor
 * @implements Queueable
 * @description
 * Queueable Apex class that processes a list of `EmailMessage` records by invoking a webhook call for each message.
 * This is useful for asynchronous batch processing of webhook calls, especially when throttling or delay is required between calls.
 *
 * @notes
 * - Designed to be used when email-triggered webhook calls must be deferred or processed in controlled batches.
 * - Catches and logs individual processing failures without aborting the entire queue job.
 * - Delegates actual webhook logic to `RI_VoiceAIWebhookService.processCallWebhook(email)`.
 *
 * @author Ranjan
 */
public with sharing class RI_VoiceAICallQueueProcessor implements Queueable, Database.AllowsCallouts {
    // List of EmailMessage records to be processed
    private List<EmailMessage> emailsToProcess;

    /**
     * @constructor RI_VoiceAICallQueueProcessor
     * @description
     * Constructs a new instance of the Queueable processor with a list of emails to handle.
     *
     * @param emailsToProcess List of EmailMessage records that will be processed in the queue job.
     */
    public RI_VoiceAICallQueueProcessor(List<EmailMessage> emailsToProcess) {
        this.emailsToProcess = emailsToProcess;
    }

    /**
     * @method execute
     * @description
     * Executes the queue job, processing each EmailMessage in the provided list by calling the webhook service.
     * Any exception during the processing of individual emails is logged and processing continues.
     *
     * @param context QueueableContext provided by the platform to manage queue state.
     *
     * @example
     * List<EmailMessage> emails = [SELECT Id, Subject FROM EmailMessage WHERE CreatedDate = TODAY];
     * System.enqueueJob(new RI_VoiceAICallQueueProcessor(emails));
     */
    public void execute(QueueableContext context) {
        System.attachFinalizer(new RI_VoiceAICallQueueFinalizer());
        for (EmailMessage email : emailsToProcess) {
            try {
                RI_VoiceAIWebhookService.processCallWebhook(email);
            } catch (Exception e) {
                Logger.error('Error processing email ' + email.Id + ': ' + e.getMessage());
                Logger.saveLog();
            }
        }
    }
}
