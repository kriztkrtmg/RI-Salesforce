/**
 * @class RI_EventLogger
 * @description
 * Handles the creation of `Event` records in Salesforce to log the outcomes of Voice AI webhook callbacks.
 *
 * This logger captures key metadata from the webhook response such as the call status, SID, conversation ID,
 * and links the log to the originating `EmailMessage` and related record. It serves as an audit trail for webhook transactions.
 *
 * @notes
 * - Declared with `with sharing` to honor the current user's sharing rules.
 * - PMD ApexCRUDViolation is suppressed; ensure proper CRUD and FLS validations in production environments.
 *
 * @author
 * Ranjan
 */
@SuppressWarnings('PMD.ApexCRUDViolation')
public with sharing class RI_EventLogger {
    /**
     * @method logWebhookResult
     * @description
     * Creates and inserts a new `Event` record containing metadata from a Voice AI webhook response.
     * Links the event to the related record of the originating `EmailMessage` and provides a full trace of webhook activity.
     *
     * @param email The `EmailMessage` that initiated the webhook. Used to associate the `Event` with the related record.
     * @param response The `RI_VoiceAIResponseWrapper` containing webhook result details such as status, message, call SID, and conversation ID.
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

    /**
     * @class EventLoggerException
     * @description
     * Custom exception for errors occurring during the webhook logging process.
     */
    public class EventLoggerException extends Exception {
    }
}
