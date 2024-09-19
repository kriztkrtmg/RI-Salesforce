trigger RI_RequestTrigger on Request__c(before insert, after insert, before update, after update, after delete) {
	RI_Request.execute(Trigger.old, Trigger.new);
}
