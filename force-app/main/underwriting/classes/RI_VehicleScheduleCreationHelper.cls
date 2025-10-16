/**
 * @description Helper class for creating vehicle schedule records.
 * Extracted to reduce cognitive complexity.
 */
public with sharing class RI_VehicleScheduleCreationHelper {
    /**
     * @description Creates vehicle schedule records from submission data.
     * @param policy The policy record.
     * @param data The submission data containing vehicles.
     */
    public static void createVehicleScheduleRecords(VRNA__Policy__c policy, Map<String, Object> data) {
        if (policy == null || data == null) {
            return;
        }

        Object vehiclesObj = data.get('vehicles');
        if (vehiclesObj == null) {
            return;
        }

        List<Object> vehicles = getVehiclesList(vehiclesObj);
        if (vehicles.isEmpty()) {
            return;
        }

        Id vehicleRecordTypeId = RI_VehicleScheduleService.getVehicleRecordTypeId();
        List<VRNA__Schedule__c> schedulesToInsert = createVehicleScheduleRecords(vehicles, policy, vehicleRecordTypeId);

        if (!schedulesToInsert.isEmpty()) {
            if (Schema.sObjectType.VRNA__Schedule__c.isCreateable()) {
                insert schedulesToInsert;
            }
        }
    }

    /**
     * @description Gets the list of vehicles from the data object.
     * @param vehiclesObj The vehicles object.
     * @return List of vehicle objects.
     */
    private static List<Object> getVehiclesList(Object vehiclesObj) {
        if (vehiclesObj instanceof List<Object>) {
            return (List<Object>) vehiclesObj;
        }
        return new List<Object>();
    }

    /**
     * @description Creates Vehicle Schedule records from vehicle data.
     * @param vehicles List of vehicle objects.
     * @param policy The policy record.
     * @param vehicleRecordTypeId The Vehicle record type ID.
     * @return List of Schedule records to insert.
     */
    private static List<VRNA__Schedule__c> createVehicleScheduleRecords(
        List<Object> vehicles,
        VRNA__Policy__c policy,
        Id vehicleRecordTypeId
    ) {
        List<VRNA__Schedule__c> schedulesToInsert = new List<VRNA__Schedule__c>();

        for (Object vehicleObj : vehicles) {
            Map<String, Object> vehicle = convertVehicleToMap(vehicleObj);
            VRNA__Schedule__c schedule = createVehicleScheduleRecord(vehicle, policy, vehicleRecordTypeId);
            schedulesToInsert.add(schedule);
        }

        return schedulesToInsert;
    }

    /**
     * @description Converts a vehicle object to a map.
     * @param vehicleObj The vehicle object to convert.
     * @return Map of vehicle data.
     */
    private static Map<String, Object> convertVehicleToMap(Object vehicleObj) {
        Map<String, Object> vehicle = new Map<String, Object>();
        if (vehicleObj instanceof Map<String, Object>) {
            vehicle = (Map<String, Object>) vehicleObj;
        } else if (vehicleObj instanceof Map<Object, Object>) {
            Map<Object, Object> tempMap = (Map<Object, Object>) vehicleObj;
            for (Object key : tempMap.keySet()) {
                vehicle.put(String.valueOf(key), tempMap.get(key));
            }
        }
        return vehicle;
    }

    /**
     * @description Creates a Vehicle Schedule record from vehicle data.
     * @param vehicle Map of vehicle data.
     * @param policy The policy record.
     * @param vehicleRecordTypeId The Vehicle record type ID.
     * @return Schedule record.
     */
    private static VRNA__Schedule__c createVehicleScheduleRecord(
        Map<String, Object> vehicle,
        VRNA__Policy__c policy,
        Id vehicleRecordTypeId
    ) {
        VRNA__Schedule__c schedule = new VRNA__Schedule__c();
        schedule.RecordTypeId = vehicleRecordTypeId;
        schedule.VRNA__Policy__c = policy.Id;
        schedule.VRNA__Account__c = policy.VRNA__Account__c;
        schedule.VRNA__Year__c = getStringValue(vehicle.get('year'));
        schedule.VRNA__Make__c = getStringValue(vehicle.get('make'));
        schedule.VRNA__Model__c = getStringValue(vehicle.get('model'));
        schedule.VRNA__Body_Type__c = getStringValue(vehicle.get('body'));
        schedule.VRNA__V_I_N__c = getStringValue(vehicle.get('vin'));
        schedule.VRNA__Cost_New__c = getDecimalValue(vehicle.get('costNew'));

        // Store the actual mileage value
        Decimal mileage = getDecimalValue(vehicle.get('mileage'));
        schedule.Vehicle_Mileage__c = mileage;

        // Automatically set Work/School checkboxes based on mileage
        if (mileage != null) {
            if (mileage < 15) {
                // "Work/School less than 15 Miles" checkbox
                schedule.VRNA__X15_Miles__c = true;
                schedule.VRNA__X15_Miles2__c = false;
            } else {
                // "Work/School 15 Miles +" checkbox
                schedule.VRNA__X15_Miles__c = false;
                schedule.VRNA__X15_Miles2__c = true;
            }
        } else {
            // No mileage provided - uncheck both
            schedule.VRNA__X15_Miles__c = false;
            schedule.VRNA__X15_Miles2__c = false;
        }
        schedule.VRNA__Full_Name__c = buildVehicleDisplayName(vehicle);
        return schedule;
    }

    /**
     * @description Builds the vehicle display name from vehicle data.
     * @param vehicle Map of vehicle data.
     * @return Vehicle display name string.
     */
    private static String buildVehicleDisplayName(Map<String, Object> vehicle) {
        List<String> nameParts = new List<String>();

        String year = getStringValue(vehicle.get('year'));
        String make = getStringValue(vehicle.get('make'));
        String model = getStringValue(vehicle.get('model'));
        String vin = getStringValue(vehicle.get('vin'));

        if (String.isNotBlank(year)) {
            nameParts.add(year);
        }
        if (String.isNotBlank(make)) {
            nameParts.add(make);
        }
        if (String.isNotBlank(model)) {
            nameParts.add(model);
        }

        String displayName = String.join(nameParts, ' ');

        if (String.isBlank(displayName) && String.isNotBlank(vin)) {
            displayName = 'VIN: ' + vin;
        }

        return displayName;
    }

    /**
     * @description Safely converts a value to decimal.
     * @param obj The object to convert.
     * @return Decimal value or null.
     */
    private static Decimal getDecimalValue(Object obj) {
        if (obj == null) {
            return null;
        }
        try {
            return Decimal.valueOf(String.valueOf(obj));
        } catch (Exception e) {
            return null;
        }
    }

    /**
     * @description Safely converts a value to boolean.
     * @param obj The object to convert.
     * @return Boolean value or false.
     */
    private static Boolean getBooleanValue(Object obj) {
        if (obj == null) {
            return false;
        }
        if (obj instanceof Boolean) {
            return (Boolean) obj;
        }
        return Boolean.valueOf(String.valueOf(obj));
    }

    /**
     * @description Safely converts a value to string.
     * @param obj The object to convert.
     * @return String value or null.
     */
    private static String getStringValue(Object obj) {
        if (obj == null) {
            return null;
        }
        return String.valueOf(obj);
    }
}
