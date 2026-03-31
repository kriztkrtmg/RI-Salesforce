trigger RI_QuoteAssistTrigger on Quote_Assist__c(after insert, after update) {
    RI_QuoteAssistNotificationService.handleQuoteAssistTrigger(Trigger.new, Trigger.isUpdate ? Trigger.oldMap : null);
}
