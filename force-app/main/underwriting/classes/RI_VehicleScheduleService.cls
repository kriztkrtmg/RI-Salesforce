/**
 * @description Service for vehicle schedule operations.
 * Handles creation and management of vehicle schedule records.
 */
@SuppressWarnings('PMD.ApexCRUDViolation')
public with sharing class RI_VehicleScheduleService {
    /**
     * @description Gets the Vehicle record type ID.
     * @return The Vehicle record type ID.
     */
    public static Id getVehicleRecordTypeId() {
        Map<String, Schema.RecordTypeInfo> recordTypeMap = Schema.sObjectType.VRNA__Schedule__c.getRecordTypeInfosByName();
        if (!recordTypeMap.containsKey('Vehicle')) {
            throw new RI_SubmitToUnderwriterException('Vehicle record type not found for VRNA__Schedule__c');
        }
        return recordTypeMap.get('Vehicle').getRecordTypeId();
    }

    /**
     * @description Gets the Vehicle record type ID for LWC.
     * @return The Vehicle record type ID.
     */
    @AuraEnabled(cacheable=true)
    public static Id getVehicleRecordTypeIdForLWC() {
        return getVehicleRecordTypeId();
    }

    /**
     * @description Gets vehicle schedules for a policy.
     * @param policyId The policy ID.
     * @param vehicleRecordTypeId The Vehicle record type ID.
     * @return List of vehicle schedule records.
     */
    public static List<VRNA__Schedule__c> getVehicleSchedulesForPolicy(Id policyId, Id vehicleRecordTypeId) {
        return [
            SELECT
                Id,
                VRNA__Full_Name__c,
                VRNA__Make__c,
                VRNA__Model__c,
                VRNA__Year__c,
                VRNA__V_I_N__c,
                VRNA__Body_Type__c,
                VRNA__Cost_New__c,
                VRNA__X15_Miles__c,
                VRNA__X15_Miles2__c
            FROM VRNA__Schedule__c
            WHERE VRNA__Policy__c = :policyId AND RecordTypeId = :vehicleRecordTypeId
            ORDER BY CreatedDate ASC
        ];
    }

    /**
     * @description Converts vehicle schedule records to vehicle maps.
     * @param schedules List of vehicle schedule records.
     * @return List of vehicle maps.
     */
    public static List<Map<String, Object>> convertSchedulesToVehicles(List<VRNA__Schedule__c> schedules) {
        List<Map<String, Object>> vehicles = new List<Map<String, Object>>();
        for (Integer i = 0; i < schedules.size(); i++) {
            VRNA__Schedule__c schedule = schedules[i];
            Map<String, Object> vehicle = createVehicleMap(schedule, i + 1);
            vehicles.add(vehicle);
        }
        return vehicles;
    }

    /**
     * @description Creates a vehicle map from a schedule record.
     * @param schedule The schedule record.
     * @param vehicleNumber The vehicle number.
     * @return Vehicle map.
     */
    private static Map<String, Object> createVehicleMap(VRNA__Schedule__c schedule, Integer vehicleNumber) {
        Map<String, Object> vehicle = new Map<String, Object>();
        vehicle.put('id', schedule.Id);
        vehicle.put('vehicleNumber', vehicleNumber);
        vehicle.put('year', getStringValue(schedule.VRNA__Year__c));
        vehicle.put('make', getStringValue(schedule.VRNA__Make__c));
        vehicle.put('model', getStringValue(schedule.VRNA__Model__c));
        vehicle.put('body', getStringValue(schedule.VRNA__Body_Type__c));
        vehicle.put('vin', getStringValue(schedule.VRNA__V_I_N__c));
        vehicle.put('costNew', getStringValue(schedule.VRNA__Cost_New__c));
        vehicle.put('x15Miles', schedule.VRNA__X15_Miles__c);
        vehicle.put('x15Miles2', schedule.VRNA__X15_Miles2__c);
        Decimal mileageValue = schedule.VRNA__X15_Miles__c != null
            ? schedule.VRNA__X15_Miles__c
            : schedule.VRNA__X15_Miles2__c;
        vehicle.put('mileage', mileageValue != null ? String.valueOf(mileageValue) : '');
        vehicle.put('displayName', buildVehicleDisplayName(schedule));
        return vehicle;
    }

    /**
     * @description Builds vehicle display name from schedule record.
     * @param schedule The schedule record.
     * @return Vehicle display name string.
     */
    private static String buildVehicleDisplayName(VRNA__Schedule__c schedule) {
        // If VRNA__Full_Name__c exists, use it
        if (String.isNotBlank(schedule.VRNA__Full_Name__c)) {
            return schedule.VRNA__Full_Name__c;
        }

        // Build from individual fields
        List<String> nameParts = new List<String>();

        String year = getStringValue(schedule.VRNA__Year__c);
        String make = getStringValue(schedule.VRNA__Make__c);
        String model = getStringValue(schedule.VRNA__Model__c);
        String vin = getStringValue(schedule.VRNA__V_I_N__c);

        // Add non-blank parts to name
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

        // If no year/make/model, use VIN
        if (String.isBlank(displayName) && String.isNotBlank(vin)) {
            displayName = 'VIN: ' + vin;
        }

        return displayName;
    }

    /**
     * @description Gets vehicle schedules for a policy and converts them to maps.
     * @param policyId The policy ID.
     * @param vehicleRecordTypeId The Vehicle record type ID.
     * @return List of vehicle maps.
     */
    @AuraEnabled(cacheable=true)
    public static List<Map<String, Object>> getVehicleSchedulesForPolicyLWC(Id policyId, Id vehicleRecordTypeId) {
        List<VRNA__Schedule__c> schedules = getVehicleSchedulesForPolicy(policyId, vehicleRecordTypeId);
        return convertSchedulesToVehicles(schedules);
    }

    /**
     * @description Safely converts a value to string.
     * @param value The value to convert.
     * @return String value or null.
     */
    private static String getStringValue(Object value) {
        if (value == null) {
            return null;
        }
        return String.valueOf(value);
    }
}
