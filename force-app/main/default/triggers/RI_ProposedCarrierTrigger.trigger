trigger RI_ProposedCarrierTrigger on Proposed_Carrier__c(before insert, before update, after insert) {
	RI_ProposedCarrier.execute(Trigger.old, Trigger.new);
}
