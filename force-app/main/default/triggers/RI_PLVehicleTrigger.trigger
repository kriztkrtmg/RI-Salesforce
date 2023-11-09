trigger RI_PLVehicleTrigger on VRNA__PL_Vehicle__c (before insert, after insert, before update, after update) {
    RI_PLVehicleTriggerHandler.execute(Trigger.old, Trigger.new);
}