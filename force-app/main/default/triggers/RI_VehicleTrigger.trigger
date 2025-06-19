/**
 * AFTER:
 * 		INSERT:
 * 			a. [updateUniqueKey] - Method to update Unique_Key__c field with record ID on Vehicle__c.
 *
 */
trigger RI_VehicleTrigger on Vehicle__c(after insert, after update) {
    RI_VehicleHandler.execute(Trigger.old, Trigger.new);
}
