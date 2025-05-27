@SuppressWarnings('PMD.ApexCRUDViolation')
public with sharing class RI_VoiceAIWebhookService {
    public class TaskInfoWrapper {
        public String notice;
        public String comments;
    }

    public static void processCallWebhook(EmailMessage email) {
        try {
            // Get the related Policy record
            VRNA__Policy__c policy = getRelatedPolicy(email.RelatedToId);

            if (policy == null) {
                throw new VoiceAIWebhookException('No related Policy found for email: ' + email.Id);
            }

            TaskInfoWrapper taskInfoWrapper = getRelatedTaskInfo(policy.Id);

            // Build the webhook payload
            RI_VoiceAIPayloadFactory.VoiceAIPayload payload = RI_VoiceAIPayloadFactory.buildPayload(
                email,
                policy,
                taskInfoWrapper
            );

            // Send the webhook
            RI_VoiceAIResponseWrapper response = RI_VoiceAIAdapter.sendWebhook(payload);

            // Log the result
            RI_EventLogger.logWebhookResult(email, response);

            // Mark the email as processed
            email.Is_Webhook_Triggered__c = true;
            update email;
        } catch (Exception e) {
            System.debug(LoggingLevel.ERROR, 'Error processing webhook for email ' + email.Id + ': ' + e.getMessage());
            throw new VoiceAIWebhookException('Error processing webhook: ' + e.getMessage());
        }
    }

    private static VRNA__Policy__c getRelatedPolicy(Id policyId) {
        List<VRNA__Policy__c> policies = [
            SELECT
                Id,
                VRNA__Policy_Number__c,
                VRNA__Status__c,
                VRNA__Issuing_Carrier__r.Name,
                VRNA__Policy_Type__c,
                VRNA__Billing_Company__r.Payment_Link__c,
                Payment_Type__c,
                Pay_Mode__c,
                VRNA__Account__r.Name,
                VRNA__Account__r.Phone,
                VRNA__Account__r.VRNA__Email__c,
                VRNA__Cancellation_Date__c,
                VRNA__Cancellation_Reason__c,
                VRNA__Branch__c,
                Agency_Phones__c,
                Agency_Timings__c
            FROM VRNA__Policy__c
            WHERE Id = :policyId
            LIMIT 1
        ];

        return policies.isEmpty() ? null : policies[0];
    }

    private static TaskInfoWrapper getRelatedTaskInfo(Id policyId) {
        TaskInfoWrapper taskInfoWrapper = new TaskInfoWrapper();
        taskInfoWrapper.notice = null;
        taskInfoWrapper.comments = null;
        return taskInfoWrapper;
    }

    public class VoiceAIWebhookException extends Exception {
    }
}
