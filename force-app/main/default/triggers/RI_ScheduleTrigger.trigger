trigger RI_ScheduleTrigger on VRNA__PL_Schedule__c (before insert, after insert, before update, after update) {
    RI_ScheduleTriggerHandler.execute(Trigger.old, Trigger.new);
}