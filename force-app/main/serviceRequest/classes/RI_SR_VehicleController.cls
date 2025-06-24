/**
 * Apex controller to support Lightning/Aura components in retrieving vehicle details
 * based on a comma-separated list of vehicle record IDs.
 */
public with sharing class RI_SR_VehicleController {
    /**
     * Retrieves vehicle records from the VRNA__PL_Vehicle__c object based on the given
     * comma-separated list of record IDs.
     *
     * @param commaSeparatedIds A string containing comma-separated Salesforce record IDs.
     * @return A list of VRNA__PL_Vehicle__c records matching the provided IDs.
     * @throws AuraHandledException if an error occurs while retrieving the records.
     */
    @AuraEnabled
    public static List<VRNA__PL_Vehicle__c> getRemovedVehicles(String commaSeparatedIds) {
        try {
            // Return an empty list if input is blank or null
            if (String.isBlank(commaSeparatedIds)) {
                return new List<VRNA__PL_Vehicle__c>();
            }

            // Convert comma-separated string into a list of record IDs
            List<String> idList = commaSeparatedIds.split(',');

            // Query and return the list of matching vehicle records
            return [
                SELECT
                    Id,
                    VRNA__Vehicle_VINIdentifier__c,
                    VRNA__Vehicle_ManufacturersName__c,
                    VRNA__Vehicle_ModelName__c,
                    VRNA__Vehicle_ModelYear__c
                FROM VRNA__PL_Vehicle__c
                WHERE Id IN :idList
            ];
        } catch (Exception ex) {
            // Throw a handled exception with a user-friendly message
            throw new AuraHandledException('Failed to retrieve removed vehicles: ' + ex.getMessage());
        }
    }
}
