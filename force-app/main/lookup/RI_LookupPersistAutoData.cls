/**
 * @description RI_LookupPersistAutoData
 * @author Sushant Babu Luitel
 * @date 2025-06-11
 */
public with sharing class RI_LookupPersistAutoData {
    /**
     * @description persist auto prefill details
     * @param response
     * @param accountId
     */
    public static void persistAutoPrefillDetails(RI_Lookup_Auto_Prefill_Response_DTO response, String accountId) {
        Logger.debug('persistAutoPrefillDetails: ' + response);
        if (response == null) {
            return;
        }

        List<Driver__c> listDrivers = buildDriverRecord(response.drivers, accountId);
        updateAndInsertDrivers(listDrivers, accountId);

        RI_LookupPersistVehicleHelper.persistVehicleDetails(response.vehicles, accountId);
    }

    /**
     * @description build driver record
     * @param response
     * @param accountId
     * @return List<Driver__c>
     */
    private static List<Driver__c> buildDriverRecord(
        List<RI_Lookup_Auto_Prefill_Response_DTO.Driver> response,
        String accountId
    ) {
        List<Driver__c> listDrivers = new List<Driver__c>();

        if (response == null || response.isEmpty()) {
            return listDrivers;
        }

        for (RI_Lookup_Auto_Prefill_Response_DTO.Driver driver : response) {
            if (driver == null) {
                continue;
            }

            Driver__c newDriver = new Driver__c();

            newDriver.Account__c = accountId;
            assignIfNotBlankToField(driver.firstName, newDriver, 'First_Name__c');
            assignIfNotBlankToField(driver.middleName, newDriver, 'Middle_Name__c');
            assignIfNotBlankToField(driver.lastName, newDriver, 'Last_Name__c');
            assignIfNotBlankToField(driver.gender, newDriver, 'Gender__c');
            assignIfNotBlankToField(driver.maritalStatus, newDriver, 'Marital_Status__c');
            assignIfNotBlankToField(driver.memberCode, newDriver, 'Member_Code__c');

            if (String.isNotBlank(driver.dateOfBirth)) {
                newDriver.Date_of_Birth__c = parseToSFDate(driver.dateOfBirth);
            }
            if (String.isNotBlank(driver.verificationDate)) {
                newDriver.Verification_Date__c = parseToSFDate(driver.verificationDate);
            }
            newDriver.Lookup_Source__c = 'FENRIS';
            listDrivers.add(newDriver);
        }
        return listDrivers;
    }

    /**
     * @description update and insert drivers
     * @param drivers
     * @param accountId
     */
    private static void updateAndInsertDrivers(List<Driver__c> drivers, String accountId) {
        if (drivers.isEmpty() || !Schema.sObjectType.Driver__c.isCreateable()) {
            return;
        }

        // Build a set of first and last name combinations
        Set<String> firstNameLastNameSet = buildFirstNameLastNameSet(drivers);
        if (firstNameLastNameSet.isEmpty()) {
            return;
        }

        Map<String, Driver__c> existingDriversMap = getExistingDrivers(accountId);
        List<Driver__c> driversToInsert = filterDriversToInsert(drivers, existingDriversMap);
        List<Driver__c> driversToUpdate = filterDriversToUpdate(drivers, existingDriversMap);

        // Insert only the non-duplicate drivers
        if (!driversToInsert.isEmpty()) {
            insert driversToInsert;
        }

        // Update drivers if they exist
        if (!driversToUpdate.isEmpty() && Schema.sObjectType.Driver__c.isUpdateable()) {
            update driversToUpdate;
        }
    }

    /**
     * @description filter drivers to insert
     * @param drivers
     * @param existingDriversMap
     * @return List<Driver__c>
     */
    private static List<Driver__c> filterDriversToInsert(
        List<Driver__c> drivers,
        Map<String, Driver__c> existingDriversMap
    ) {
        List<Driver__c> driversToInsert = new List<Driver__c>();
        for (Driver__c driver : drivers) {
            String fullName = (driver.First_Name__c + ' ' + driver.Last_Name__c).toLowerCase();
            if (!existingDriversMap.containsKey(fullName)) {
                driversToInsert.add(driver);
            }
        }
        return driversToInsert;
    }

    /**
     * @description filter drivers to update
     * @param drivers
     * @param existingDriversMap
     * @return List<Driver__c>
     */
    private static List<Driver__c> filterDriversToUpdate(
        List<Driver__c> drivers,
        Map<String, Driver__c> existingDriversMap
    ) {
        List<Driver__c> driversToUpdate = new List<Driver__c>();
        for (Driver__c driver : drivers) {
            String fullName = (driver.First_Name__c + ' ' + driver.Last_Name__c).toLowerCase();
            if (existingDriversMap.containsKey(fullName)) {
                driver.Id = existingDriversMap.get(fullName).Id;
                driversToUpdate.add(driver);
            }
        }
        return driversToUpdate;
    }

    /**
     * @description parse to SF date
     * @param dateString
     * @return Date
     */
    private static Date parseToSFDate(String dateString) {
        if (String.isBlank(dateString)) {
            return null;
        }
        return Date.valueOf(dateString);
    }

    /**
     * @description assign if not blank to field
     * @param value
     * @param obj
     * @param fieldName
     */
    private static void assignIfNotBlankToField(String value, SObject obj, String fieldName) {
        if (String.isBlank(value)) {
            return;
        }

        try {
            obj.put(fieldName, value);
        } catch (Exception e) {
            Logger.error('Error assigning value "' + value + '" to field "' + fieldName + '": ' + e.getMessage());
        }
    }

    /**
     * @description build first name last name set
     * @param drivers
     * @return Set<String>
     */
    private static Set<String> buildFirstNameLastNameSet(List<Driver__c> drivers) {
        Set<String> fullNameSet = new Set<String>();

        for (Driver__c driver : drivers) {
            if (String.isNotBlank(driver.First_Name__c) && String.isNotBlank(driver.Last_Name__c)) {
                fullNameSet.add((driver.First_Name__c + ' ' + driver.Last_Name__c).toLowerCase());
            }
        }

        return fullNameSet;
    }

    /**
     * @description get existing drivers from SF
     * @param accountId
     * @return Map<String, Driver__c>
     */
    private static Map<String, Driver__c> getExistingDrivers(String accountId) {
        Map<String, Driver__c> existingDriversMap = new Map<String, Driver__c>();

        List<Driver__c> existingDrivers = [
            SELECT Id, First_Name__c, Last_Name__c
            FROM Driver__c
            WHERE Account__c = :accountId AND First_Name__c != NULL AND Last_Name__c != NULL
        ];

        for (Driver__c existingDriver : existingDrivers) {
            String fullName = (existingDriver.First_Name__c + ' ' + existingDriver.Last_Name__c).toLowerCase();
            existingDriversMap.put(fullName, existingDriver);
        }

        return existingDriversMap;
    }
}
