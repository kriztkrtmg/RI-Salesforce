/**
 * @author: Davleen Kaur
 * @date: 2025-09-18
 * @description Utility class for mapping driver-related data into normalized DTO structures.
 *              Handles driver information mapping from schedule records.
 */
public with sharing class RI_DriverMapper {

    /**
     * @description Maps drivers to DTO structure from schedule records
     * @param schedules List of VRNA__PL_Schedule__c records to process
     * @return List<Map<String, Object>> containing driver information
     */
    public static List<Map<String, Object>> mapDriversToDto(List<VRNA__PL_Schedule__c> schedules) {
        List<Map<String, Object>> drivers = new List<Map<String, Object>>();
        
        if (schedules == null || schedules.isEmpty()) {
            return drivers;
        }

        for (VRNA__PL_Schedule__c schedule : schedules) {
            if (isDriverSchedule(schedule)) {
                Map<String, Object> driverMap = buildDriverMap(schedule);
                drivers.add(driverMap);
            }
        }
        
        return drivers;
    }

    /**
     * @description Checks if a schedule record represents a driver
     * @param schedule The schedule record to check
     * @return Boolean true if the schedule is for a driver
     */
    private static Boolean isDriverSchedule(VRNA__PL_Schedule__c schedule) {
        return schedule.RecordType?.Name == 'PL Drivers';
    }

    /**
     * @description Builds a complete driver map from schedule information
     * @param schedule The schedule record containing driver information
     * @return Map<String, Object> containing driver information
     */
    private static Map<String, Object> buildDriverMap(VRNA__PL_Schedule__c schedule) {
        Map<String, Object> driverMap = new Map<String, Object>();
        
        // Driver name
        String fullName = buildDriverName(schedule);
        driverMap.put('name', fullName);

        // Driver age
        addDriverAge(driverMap, schedule);

        // License information
        addLicenseInformation(driverMap, schedule);

        return driverMap;
    }

    /**
     * @description Builds the full driver name from first and last name
     * @param schedule The schedule record containing name information
     * @return String the full driver name
     */
    private static String buildDriverName(VRNA__PL_Schedule__c schedule) {
        String firstName = schedule.VRNA__Driver_GivenName__c != null ? schedule.VRNA__Driver_GivenName__c : '';
        String lastName = schedule.VRNA__Driver_Surname__c != null ? schedule.VRNA__Driver_Surname__c : '';
        return (firstName + ' ' + lastName).trim();
    }

    /**
     * @description Adds driver age to the driver map
     * @param driverMap The map to add age to
     * @param schedule The schedule record containing birth date
     */
    private static void addDriverAge(Map<String, Object> driverMap, VRNA__PL_Schedule__c schedule) {
        if (schedule.VRNA__Driver_BirthDate__c != null) {
            Integer age = Date.today().year() - schedule.VRNA__Driver_BirthDate__c.year();
            driverMap.put('age', String.valueOf(age));
        }
    }

    /**
     * @description Adds license information to the driver map
     * @param driverMap The map to add license information to
     * @param schedule The schedule record containing license information
     */
    private static void addLicenseInformation(Map<String, Object> driverMap, VRNA__PL_Schedule__c schedule) {
        driverMap.put('licenseNumber', schedule.VRNA__Driver_LicenseNumberIdentifier__c);
        driverMap.put('licensedState', schedule.VRNA__Driver_LicensedStateOrProvinceCode__c);
        
        String licenseIssueDate = schedule.VRNA__Driver_LicensedDate__c != null ? 
                                 String.valueOf(schedule.VRNA__Driver_LicensedDate__c) : null;
        driverMap.put('licenseIssueDate', licenseIssueDate);
    }
}
