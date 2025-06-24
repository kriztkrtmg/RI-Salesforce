/**
 * Apex controller to support Lightning/Aura components in retrieving driver details
 * based on a comma-separated list of record IDs.
 */
public without sharing class RI_SR_DriverController {
    /**
     * Retrieves driver records from the VRNA__PL_Schedule__c object based on the given
     * comma-separated list of driver record IDs.
     *
     * @param commaSeparatedIds A string containing comma-separated Salesforce record IDs.
     * @return A list of VRNA__PL_Schedule__c records matching the provided IDs.
     * @throws AuraHandledException if an error occurs while retrieving the records.
     */
    @AuraEnabled
    public static List<VRNA__PL_Schedule__c> getRemovedDrivers(String commaSeparatedIds) {
        try {
            // Return an empty list if input is blank
            if (String.isBlank(commaSeparatedIds)) {
                return new List<VRNA__PL_Schedule__c>();
            }

            // Split the comma-separated string into a list of IDs
            List<String> idList = commaSeparatedIds.split(',');

            // Query and return the matching driver records
            return [
                SELECT
                    Id,
                    VRNA__Driver_GivenName__c,
                    VRNA__Driver_Surname__c,
                    VRNA__Driver_BirthDate__c,
                    VRNA__Driver_LicenseNumberIdentifier__c,
                    VRNA__Driver_LicensedDate__c
                FROM VRNA__PL_Schedule__c
                WHERE Id IN :idList
            ];
        } catch (Exception ex) {
            // Handle any unexpected errors and return a user-friendly message
            throw new AuraHandledException('Failed to retrieve removed drivers: ' + ex.getMessage());
        }
    }
}
