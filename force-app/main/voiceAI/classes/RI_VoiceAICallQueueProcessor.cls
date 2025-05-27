public class RI_VoiceAICallQueueProcessor implements Queueable {
    private List<EmailMessage> emailsToProcess;

    public RI_VoiceAICallQueueProcessor(List<EmailMessage> emailsToProcess) {
        this.emailsToProcess = emailsToProcess;
    }

    public void execute(QueueableContext context) {
        for (EmailMessage email : emailsToProcess) {
            try {
                RI_VoiceAIWebhookService.processCallWebhook(email);
            } catch (Exception e) {
                System.debug(LoggingLevel.ERROR, 'Error processing email ' + email.Id + ': ' + e.getMessage());
            }
        }
    }
}
