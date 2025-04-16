trigger RI_ScheduleTrigger on VRNA__PL_Schedule__c(
	before insert,
	after insert,
	before update,
	after update,
	after delete
) {
	RI_Schedule.execute(Trigger.old, Trigger.new);
}
