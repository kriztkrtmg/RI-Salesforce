trigger RI_ProposedCarrierTrigger on Proposed_Carrier__c(before insert, before update, after insert, after delete) {
    RI_ProposedCarrier.execute(Trigger.old, Trigger.new);

    if (Trigger.isAfter && Trigger.isInsert) {
        RI_QuoteAssistStageChangeHelper.handleQuoteInserted(Trigger.new);
    }
}
