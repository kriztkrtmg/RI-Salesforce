trigger RI_PartnerTrigger on Partner__c(before insert, after insert, before update, after update, after delete) {
	RI_Partner.execute(Trigger.old, Trigger.new);
}
