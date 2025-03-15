trigger RI_ClaimsTrigger on VRNA__Claims__c(before insert, after insert, before update, after update) {
	RI_ClaimsTriggerHandler.execute(Trigger.old, Trigger.new);
}