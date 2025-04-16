trigger RI_VehicleScheduleTrigger on VRNA__PL_Vehicle__c(
	before insert,
	after insert,
	before update,
	after update,
	after delete
) {
	RI_Schedule_Vehicle.execute(Trigger.old, Trigger.new);
}
