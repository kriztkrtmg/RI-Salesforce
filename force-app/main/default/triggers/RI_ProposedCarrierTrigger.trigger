trigger RI_ProposedCarrierTrigger on Proposed_Carrier__c (before insert, before update) {
    RI_ProposedCarrier.execute(Trigger.old, Trigger.new);
}