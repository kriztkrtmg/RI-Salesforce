trigger RI_DocusealWebhookAfterInsertTrigger on Docuseal_Webhook_Entry__c (after insert) {
    if (Trigger.isAfter && Trigger.isInsert) {
        RI_DocusealWebhookTriggerHandler.handleAfterInsert(Trigger.new);
    }
}