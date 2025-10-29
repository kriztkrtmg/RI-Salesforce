/**
 * @description Service for driver schedule operations.
 * Handles creation and management of driver schedule records.
 */
@SuppressWarnings('PMD.ApexCRUDViolation')
public with sharing class RI_DriverScheduleService {
    /**
     * @description Gets the Driver record type ID.
     * @return The Driver record type ID.
     */
    public static Id getDriverRecordTypeId() {
        Map<String, Schema.RecordTypeInfo> recordTypeMap = Schema.sObjectType.VRNA__Schedule__c.getRecordTypeInfosByName();
        if (!recordTypeMap.containsKey('Driver')) {
            throw new RI_SubmitToUnderwriterException('Driver record type not found for VRNA__Schedule__c');
        }
        return recordTypeMap.get('Driver').getRecordTypeId();
    }

    /**
     * @description Gets the Driver record type ID for LWC.
     * @return The Driver record type ID.
     */
    @AuraEnabled(cacheable=true)
    public static Id getDriverRecordTypeIdForLWC() {
        return getDriverRecordTypeId();
    }

    /**
     * @description Gets driver schedules for a policy.
     * @param policyId The policy ID.
     * @param driverRecordTypeId The Driver record type ID.
     * @return List of driver schedule records.
     */
    public static List<VRNA__Schedule__c> getDriverSchedulesForPolicy(Id policyId, Id driverRecordTypeId) {
        return [
            SELECT
                Id,
                VRNA__Full_Name__c,
                VRNA__First_Name__c,
                VRNA__Middle_Name__c,
                VRNA__Last_Name__c,
                VRNA__Date_of_Birth__c,
                VRNA__Sex__c,
                VRNA__Marital_Stat__c,
                VRNA__Driver_s_License_Number__c,
                VRNA__State_Lic__c
            FROM VRNA__Schedule__c
            WHERE VRNA__Policy__c = :policyId AND RecordTypeId = :driverRecordTypeId
            ORDER BY CreatedDate ASC
        ];
    }

    /**
     * @description Converts driver schedule records to driver maps.
     * @param schedules List of driver schedule records.
     * @return List of driver maps.
     */
    public static List<Map<String, Object>> convertSchedulesToDrivers(List<VRNA__Schedule__c> schedules) {
        List<Map<String, Object>> drivers = new List<Map<String, Object>>();
        for (Integer i = 0; i < schedules.size(); i++) {
            VRNA__Schedule__c schedule = schedules[i];
            Map<String, Object> driver = createDriverMap(schedule, i + 1);
            drivers.add(driver);
        }
        return drivers;
    }

    /**
     * @description Creates a driver map from a schedule record.
     * @param schedule The schedule record.
     * @param driverNumber The driver number.
     * @return Driver map.
     */
    private static Map<String, Object> createDriverMap(VRNA__Schedule__c schedule, Integer driverNumber) {
        Map<String, Object> driver = new Map<String, Object>();
        driver.put('id', schedule.Id);
        driver.put('driverNumber', driverNumber);
        driver.put('firstName', getStringValue(schedule.VRNA__First_Name__c));
        driver.put('middleName', getStringValue(schedule.VRNA__Middle_Name__c));
        driver.put('lastName', getStringValue(schedule.VRNA__Last_Name__c));
        driver.put('dateOfBirth', getStringValue(schedule.VRNA__Date_of_Birth__c));
        driver.put('gender', getStringValue(schedule.VRNA__Sex__c));
        driver.put('maritalStatus', getStringValue(schedule.VRNA__Marital_Stat__c));
        driver.put('driversLicenseNumber', getStringValue(schedule.VRNA__Driver_s_License_Number__c));
        driver.put('stateLicensed', getStringValue(schedule.VRNA__State_Lic__c));
        driver.put('displayName', buildDriverDisplayName(schedule));
        return driver;
    }

    /**
     * @description Builds driver display name from schedule record.
     * @param schedule The schedule record.
     * @return Driver display name string.
     */
    private static String buildDriverDisplayName(VRNA__Schedule__c schedule) {
        // Build from first and last name (ignore VRNA__Full_Name__c to ensure consistent formatting)
        String firstName = getStringValue(schedule.VRNA__First_Name__c);
        String lastName = getStringValue(schedule.VRNA__Last_Name__c);

        if (String.isNotBlank(lastName) && String.isNotBlank(firstName)) {
            return firstName + ' ' + lastName;
        } else if (String.isNotBlank(lastName)) {
            return lastName;
        } else if (String.isNotBlank(firstName)) {
            return firstName;
        }

        // Fallback to VRNA__Full_Name__c if individual names are not available
        if (String.isNotBlank(schedule.VRNA__Full_Name__c)) {
            return schedule.VRNA__Full_Name__c;
        }

        return 'Driver ID: ' + schedule.Id;
    }

    /**
     * @description Gets driver schedules for a policy and converts them to maps.
     * @param policyId The policy ID.
     * @param driverRecordTypeId The Driver record type ID.
     * @return List of driver maps.
     */
    @AuraEnabled(cacheable=true)
    public static List<Map<String, Object>> getDriverSchedulesForPolicyLWC(Id policyId, Id driverRecordTypeId) {
        List<VRNA__Schedule__c> schedules = getDriverSchedulesForPolicy(policyId, driverRecordTypeId);
        return convertSchedulesToDrivers(schedules);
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
