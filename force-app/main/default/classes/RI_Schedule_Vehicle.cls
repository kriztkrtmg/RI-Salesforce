@SuppressWarnings('PMD.ApexCRUDViolation')
public with sharing class RI_Schedule_Vehicle {
    // Trigger interface for context-based handlers

    public static final String PL_VEHICLE_TYPE = 'PL_Vehicle';

    interface HandleTrigger {
        void handle(VRNA__PL_Vehicle__c[] history, VRNA__PL_Vehicle__c[] current);
    }

    // Mapping of trigger contexts to their handler classes
    static Map<String, Type> handlerMap = new Map<String, Type>{
        'BEFORE_INSERT' => BeforeInsert.class,
        'BEFORE_UPDATE' => BeforeUpdate.class
    };

    // Entry point from trigger
    public static void execute(VRNA__PL_Vehicle__c[] history, VRNA__PL_Vehicle__c[] current) {
        String key = '';
        if (Trigger.isInsert && Trigger.isBefore) {
            key = 'BEFORE_INSERT';
        } else if (Trigger.isUpdate && Trigger.isBefore) {
            key = 'BEFORE_UPDATE';
        }

        Logger.info('RI_Schedule_Vehicle Trigger Context Key: ' + key);

        if (handlerMap.containsKey(key)) {
            Logger.info('Executing handler: ' + key);
            ((HandleTrigger) (handlerMap.get(key).newInstance())).handle(history, current);
        } else {
            Logger.warn('No handler found for trigger context: ' + key);
        }
    }

    // BEFORE INSERT Handler
    public with sharing class BeforeInsert implements HandleTrigger {
        public void handle(VRNA__PL_Vehicle__c[] history, VRNA__PL_Vehicle__c[] current) {
            Logger.info('Handling BEFORE INSERT context');
            handleVehicleScheduleBeforeInsert(current);
        }
    }

    // BEFORE UPDATE Handler
    public with sharing class BeforeUpdate implements HandleTrigger {
        public void handle(VRNA__PL_Vehicle__c[] history, VRNA__PL_Vehicle__c[] current) {
            Logger.info('Handling BEFORE UPDATE context');
            handleVehicleScheduleBeforeUpdate(current);
        }
    }

    // Handles logic before inserting Schedule records
    private static void handleVehicleScheduleBeforeInsert(VRNA__PL_Vehicle__c[] current) {
        List<Vehicle__c> vehiclesToInsert = new List<Vehicle__c>();
        Set<Id> policyIds = new Set<Id>();
        Map<VRNA__PL_Vehicle__c, Vehicle__c> scheduleToVehicleMap = new Map<VRNA__PL_Vehicle__c, Vehicle__c>();

        // Collect policy IDs for querying
        for (VRNA__PL_Vehicle__c schedule : current) {
            policyIds.add(schedule.VRNA__Policy__c);
        }

        Map<Id, VRNA__Policy__c> policyMap = new Map<Id, VRNA__Policy__c>(
            [SELECT Id, VRNA__Account__c FROM VRNA__Policy__c WHERE Id IN :policyIds]
        );

        List<Field_Pairing__mdt> pairingsVehicle = RI_ScheduleHelper.filterPairings(
            RI_FieldPairingSelector.getFieldPairingsForAssetType('Vehicle'),
            PL_VEHICLE_TYPE
        );

        for (VRNA__PL_Vehicle__c schedule : current) {
            Logger.info('Processing Vehicle Schedule Record: ' + schedule.Id);

            if (
                schedule.PL_Vehicle_Assets__c == null &&
                policyMap.containsKey(schedule.VRNA__Policy__c) &&
                policyMap.get(schedule.VRNA__Policy__c).VRNA__Account__c != null
            ) {
                Vehicle__c vehicle = RI_ScheduleToAssetsMapper.mapToVehicle(
                    schedule,
                    policyMap.get(schedule.VRNA__Policy__c).VRNA__Account__c,
                    pairingsVehicle
                );
                if (vehicle != null) {
                    Logger.info('Mapped Vehicle for Schedule: ' + schedule.Id);
                    vehiclesToInsert.add(vehicle);
                    scheduleToVehicleMap.put(schedule, vehicle);
                }
            } else {
                Logger.warn('Skipping schedule with existing assets: ' + schedule.PL_Vehicle_Assets__c);
            }
        }

        // Insert and update references to newly created assets
        if (!vehiclesToInsert.isEmpty()) {
            insert vehiclesToInsert;
            Logger.info('Inserted ' + vehiclesToInsert.size() + ' Vehicle record(s)');
            for (VRNA__PL_Vehicle__c schedule : scheduleToVehicleMap.keySet()) {
                schedule.PL_Vehicle_Assets__c = scheduleToVehicleMap.get(schedule).Id;
            }
        }
    }

    // Handles logic before updating Schedule records
    private static void handleVehicleScheduleBeforeUpdate(VRNA__PL_Vehicle__c[] current) {
        List<Vehicle__c> vehiclesToUpdate = new List<Vehicle__c>();
        Set<Id> policyIds = new Set<Id>();

        // Collect policy IDs for querying
        for (VRNA__PL_Vehicle__c schedule : current) {
            policyIds.add(schedule.VRNA__Policy__c);
        }

        Map<Id, VRNA__Policy__c> policyMap = new Map<Id, VRNA__Policy__c>(
            [SELECT Id, VRNA__Account__c FROM VRNA__Policy__c WHERE Id IN :policyIds]
        );

        List<Field_Pairing__mdt> pairingsVehicle = RI_ScheduleHelper.filterPairings(
            RI_FieldPairingSelector.getFieldPairingsForAssetType('Vehicle'),
            PL_VEHICLE_TYPE
        );

        for (VRNA__PL_Vehicle__c schedule : current) {
            Logger.info('Processing Vehicle Schedule Record for Update: ' + schedule.PL_Vehicle_Assets__c);

            if (
                schedule.PL_Vehicle_Assets__c != null &&
                policyMap.containsKey(schedule.VRNA__Policy__c) &&
                policyMap.get(schedule.VRNA__Policy__c).VRNA__Account__c != null
            ) {
                Vehicle__c vehicle = RI_ScheduleToAssetsMapper.mapToVehicle(
                    schedule,
                    policyMap.get(schedule.VRNA__Policy__c).VRNA__Account__c,
                    pairingsVehicle
                );
                if (vehicle != null) {
                    vehicle.Id = schedule.PL_Vehicle_Assets__c;
                    vehiclesToUpdate.add(vehicle);
                    Logger.info('Updated Vehicle mapping for driver: ' + schedule.PL_Vehicle_Assets__c);
                }
            } else {
                Logger.warn('Skipping vehicle schedule with no existing assets for update');
            }
        }

        if (!vehiclesToUpdate.isEmpty()) {
            update vehiclesToUpdate;
            Logger.info('Updated ' + vehiclesToUpdate.size() + ' Vehicle record(s)');
        }
    }
}
