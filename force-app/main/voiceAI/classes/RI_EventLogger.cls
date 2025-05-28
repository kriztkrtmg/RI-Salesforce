/**
 * @class RI_EventLogger
 * @description
 * This class is responsible for logging the results of Voice AI webhook responses into Salesforce as `Event` records.
 * It ensures that relevant response information from the webhook is captured and stored for traceability and auditing purposes.
 *
 * @notes
 * - This class uses the `with sharing` keyword to enforce the sharing rules of the current user context.
 * - Suppresses PMD's ApexCRUDViolation warning. Ensure FLS and CRUD checks are enforced as required by your org's policies.
 *
 * @author
 * Ranjan
 */
@SuppressWarnings('PMD.ApexCRUDViolation')
public with sharing class RI_EventLogger {
    /**
     * @method logWebhookResult
     * @description
     * Logs the result of a Voice AI webhook call as a Salesforce `Event` record.
     * This includes metadata like success status, message details, and associated email message.
     *
     * @param email The EmailMessage object that triggered the webhook.
     * @param response The RI_VoiceAIResponseWrapper object containing the webhook response details.
     *
     * @example
     * EmailMessage msg = [SELECT Id, RelatedToId FROM EmailMessage WHERE Id = :someId LIMIT 1];
     * RI_VoiceAIResponseWrapper response = new RI_VoiceAIResponseWrapper();
     * response.success = true;
     * response.message = 'Webhook success';
     * response.callSid = 'CA123456789';
     * response.conversation_id = 'conv-001';
     * RI_EventLogger.logWebhookResult(msg, response);
     */
    public static void logWebhookResult(EmailMessage email, RI_VoiceAIResponseWrapper response) {
        if (response == null) {
            return;
        }
        try {
            Event event = new Event(
                WhatId = email.RelatedToId,
                Subject = 'Voice AI Webhook Call',
                StartDateTime = System.now(),
                EndDateTime = System.now(),
                Type = 'Voice AI Webhook Call',
                Description = 'Webhook response: ' + response.message,
                Call_Success__c = response.success,
                Call_SID__c = response.callSid,
                Conversation_ID__c = response.conversation_id,
                Triggered_By_Email__c = System.URL.getOrgDomainUrl().toExternalForm() + '/' + email.Id
            );

            insert event;
        } catch (Exception e) {
            throw new EventLoggerException('Error logging webhook response: ' + e.getMessage());
        }
    }

    public class EventLoggerException extends Exception {
    }
}
