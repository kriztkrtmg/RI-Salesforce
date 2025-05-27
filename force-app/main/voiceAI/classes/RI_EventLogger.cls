@SuppressWarnings('PMD.ApexCRUDViolation')
public with sharing class RI_EventLogger {
    public static void logWebhookResult(EmailMessage email, RI_VoiceAIResponseWrapper response) {
        if (response == null) {
            return;
        }

        Event event = new Event(
            WhatId = email.ParentId,
            Subject = 'Voice AI Webhook Call',
            StartDateTime = System.now(),
            EndDateTime = System.now(),
            Type = 'Voice AI Webhook Call',
            Description = 'Webhook response: ' + response.message,
            Call_Success__c = response.success,
            Call_SID__c = response.callSid,
            Conversation_ID__c = response.conversation_id,
            Triggered_By_Email__c = email.Id
        );

        try {
            insert event;
        } catch (Exception e) {
            System.debug(LoggingLevel.ERROR, 'Error logging webhook response: ' + e.getMessage());
        }
    }
}
