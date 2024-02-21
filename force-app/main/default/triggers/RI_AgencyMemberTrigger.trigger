trigger RI_AgencyMemberTrigger on Agency_Member__c(
	before insert,
	after insert,
	before update,
	after update,
	after delete
) {
	RI_AgencyMemberTriggerHandler.execute(Trigger.old, Trigger.new);
}
