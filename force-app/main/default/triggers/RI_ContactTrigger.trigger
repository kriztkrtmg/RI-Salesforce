trigger RI_ContactTrigger on Contact(before insert, after insert, before update, after update) {
	RI_ContactTriggerHandler.execute(Trigger.old, Trigger.new);
}