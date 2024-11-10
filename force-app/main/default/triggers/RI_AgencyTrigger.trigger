trigger RI_AgencyTrigger on Agency__c(
	before insert
) {
	RI_Agency.execute(Trigger.old, Trigger.new);
}