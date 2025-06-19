/**
 * @description
 * RI_Vehicle is a trigger handler framework for the Vehicle__c object.
 * It supports AFTER_INSERT trigger events.
 *
 * The class follows a modular, maintainable design using an interface-based strategy pattern for each trigger context.
 *
 * Key features include:
 * - Updating unique key field on Vehicle__c with the record ID
 *
 *
 * @date
 * 2025-06-18
 */
public with sharing class RI_VehicleHandler {
    /**
     * @description Interface for handling trigger events
     */
    interface HandleTrigger {
        /**
         * @description Handles the trigger event for Vehicle__c records
         * @param history List of old Vehicle__c records
         * @param current List of new Vehicle__c records
         */
        void handle(List<Vehicle__c> history, List<Vehicle__c> current);
    }

    /**
     * @description Map of trigger context to handler class type
     */
    static Map<String, Type> handlerMap = new Map<String, Type>{ 'AFTER_INSERT' => AfterInsert.class };

    /**
     * @description Executes the appropriate trigger handler based on the trigger context
     * @param history List of old Vehicle__c records
     * @param current List of current Vehicle__c records
     */
    public static void execute(List<Vehicle__c> history, List<Vehicle__c> current) {
        String key =
            (Trigger.isBefore ? 'BEFORE_' : 'AFTER_') +
            (Trigger.isInsert ? 'INSERT' : Trigger.isUpdate ? 'UPDATE' : Trigger.isDelete ? 'DELETE' : 'UNDELETE');

        if (handlerMap.containsKey(key)) {
            ((HandleTrigger) (handlerMap.get(key).newInstance())).handle(history, current);
        }
    }

    /**
     * @description Handler class for after insert trigger events
     */
    public with sharing class AfterInsert implements HandleTrigger {
        /**
         * @description Handles the after insert trigger event
         * @param history List of old Vehicle__c records (empty for insert)
         * @param current List of new Vehicle__c records that were inserted
         */
        public void handle(List<Vehicle__c> history, List<Vehicle__c> current) {
            updateVehicleUniqueKey(current);
        }
    }

    /**
     * @description Updates the unique key field on Vehicle__c records with their record IDs
     * @param current List of Vehicle__c records that were inserted
     */
    public static void updateVehicleUniqueKey(List<Vehicle__c> current) {
        List<Vehicle__c> vehiclesToUpdate = new List<Vehicle__c>();

        for (Vehicle__c vehicle : current) {
            if (vehicle.Id != null && vehicle.Unique_Key__c != vehicle.Id) {
                vehiclesToUpdate.add(new Vehicle__c(Id = vehicle.Id, Unique_Key__c = vehicle.Id));
            }
        }

        if (vehiclesToUpdate.isEmpty() || !Schema.sObjectType.Vehicle__c.isUpdateable()) {
            return;
        }

        update vehiclesToUpdate;
    }
}
