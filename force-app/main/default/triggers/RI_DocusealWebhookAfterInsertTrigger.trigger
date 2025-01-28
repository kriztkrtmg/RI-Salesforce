/**
 * @description       : Trigger for managing docuseal webhook events
 * @author            : Arijeet
 * @last modified on  : 01-21-2025
**/
trigger RI_DocusealWebhookAfterInsertTrigger on Docuseal_Webhook_Entry__c (after insert) {
        RI_DocusealWebhookTriggerHandler.handleAfterInsert(Trigger.new);
}