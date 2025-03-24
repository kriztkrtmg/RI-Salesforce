trigger RI_ContactTrigger on Contact (before insert, after insert, before update, after update, before delete, after delete) {
	RI_ContactTriggerHandler.execute(Trigger.old, Trigger.new);
}
