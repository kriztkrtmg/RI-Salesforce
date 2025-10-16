/**
 * @description Helper class for creating driver schedule records.
 * Extracted to reduce cognitive complexity.
 */
public with sharing class RI_DriverScheduleCreationHelper {
    /**
     * @description Creates driver schedule records from submission data.
     * @param policy The policy record.
     * @param data The submission data containing drivers.
     */
    public static void createDriverScheduleRecords(VRNA__Policy__c policy, Map<String, Object> data) {
        if (policy == null || data == null) {
            return;
        }

        Object driversObj = data.get('drivers');
        if (driversObj == null) {
            return;
        }

        List<Object> drivers = getDriversList(driversObj);
        if (drivers.isEmpty()) {
            return;
        }

        Id driverRecordTypeId = RI_DriverScheduleService.getDriverRecordTypeId();
        List<VRNA__Schedule__c> schedulesToInsert = createDriverScheduleRecords(drivers, policy, driverRecordTypeId);

        if (!schedulesToInsert.isEmpty()) {
            if (Schema.sObjectType.VRNA__Schedule__c.isCreateable()) {
                insert schedulesToInsert;
            }
        }
    }

    /**
     * @description Gets the list of drivers from the data object.
     * @param driversObj The drivers object.
     * @return List of driver objects.
     */
    private static List<Object> getDriversList(Object driversObj) {
        if (driversObj instanceof List<Object>) {
            return (List<Object>) driversObj;
        }
        return new List<Object>();
    }

    /**
     * @description Creates Driver Schedule records from driver data.
     * @param drivers List of driver objects.
     * @param policy The policy record.
     * @param driverRecordTypeId The Driver record type ID.
     * @return List of Schedule records to insert.
     */
    private static List<VRNA__Schedule__c> createDriverScheduleRecords(
        List<Object> drivers,
        VRNA__Policy__c policy,
        Id driverRecordTypeId
    ) {
        List<VRNA__Schedule__c> schedulesToInsert = new List<VRNA__Schedule__c>();

        for (Object driverObj : drivers) {
            Map<String, Object> driver = convertDriverToMap(driverObj);
            VRNA__Schedule__c schedule = createDriverScheduleRecord(driver, policy, driverRecordTypeId);
            schedulesToInsert.add(schedule);
        }

        return schedulesToInsert;
    }

    /**
     * @description Converts a driver object to a map.
     * @param driverObj The driver object to convert.
     * @return Map of driver data.
     */
    private static Map<String, Object> convertDriverToMap(Object driverObj) {
        Map<String, Object> driver = new Map<String, Object>();
        if (driverObj instanceof Map<String, Object>) {
            driver = (Map<String, Object>) driverObj;
        } else if (driverObj instanceof Map<Object, Object>) {
            Map<Object, Object> tempMap = (Map<Object, Object>) driverObj;
            for (Object key : tempMap.keySet()) {
                driver.put(String.valueOf(key), tempMap.get(key));
            }
        }
        return driver;
    }

    /**
     * @description Creates a Driver Schedule record from driver data.
     * @param driver Map of driver data.
     * @param policy The policy record.
     * @param driverRecordTypeId The Driver record type ID.
     * @return Schedule record.
     */
    private static VRNA__Schedule__c createDriverScheduleRecord(
        Map<String, Object> driver,
        VRNA__Policy__c policy,
        Id driverRecordTypeId
    ) {
        VRNA__Schedule__c schedule = new VRNA__Schedule__c();
        schedule.RecordTypeId = driverRecordTypeId;
        schedule.VRNA__Policy__c = policy.Id;
        schedule.VRNA__Account__c = policy.VRNA__Account__c;
        schedule.VRNA__First_Name__c = getStringValue(driver.get('firstName'));
        schedule.VRNA__Middle_Name__c = getStringValue(driver.get('middleName'));
        schedule.VRNA__Last_Name__c = getStringValue(driver.get('lastName'));
        schedule.VRNA__Date_of_Birth__c = getDateValue(driver.get('dateOfBirth'));
        schedule.VRNA__Sex__c = getStringValue(driver.get('gender'));
        schedule.VRNA__Marital_Stat__c = getStringValue(driver.get('maritalStatus'));
        schedule.VRNA__Driver_s_License_Number__c = getStringValue(driver.get('driversLicenseNumber'));
        schedule.VRNA__State_Lic__c = getStringValue(driver.get('stateLicensed'));
        schedule.VRNA__Full_Name__c = buildDriverDisplayName(driver);
        return schedule;
    }

    /**
     * @description Builds the driver display name from driver data.
     * @param driver Map of driver data.
     * @return Driver display name string.
     */
    private static String buildDriverDisplayName(Map<String, Object> driver) {
        String firstName = getStringValue(driver.get('firstName'));
        String lastName = getStringValue(driver.get('lastName'));

        if (String.isNotBlank(lastName) && String.isNotBlank(firstName)) {
            return lastName + ', ' + firstName;
        } else if (String.isNotBlank(lastName)) {
            return lastName;
        } else if (String.isNotBlank(firstName)) {
            return firstName;
        }

        return 'Driver';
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
     * @description Safely converts a value to date.
     * @param obj The object to convert.
     * @return Date value or null.
     */
    private static Date getDateValue(Object obj) {
        if (obj == null) {
            return null;
        }
        if (obj instanceof Date) {
            return (Date) obj;
        }
        try {
            return Date.valueOf(String.valueOf(obj));
        } catch (Exception e) {
            return null;
        }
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
