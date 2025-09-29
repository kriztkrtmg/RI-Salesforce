/**
 * @class RI_RelatedServiceRecordsController
 * @description 
 * This Apex class provides an Aura-enabled method to fetch related driver and vehicle records 
 * linked to a specific Task record via the custom lookup field `Related_Task__c`.
 * It is designed to be used in Lightning components or LWC via Apex callouts.
 */
public with sharing class RI_RelatedServiceRecordsController {

    /**
     * @method getRelatedDriversAndVehicles
     * @description 
     * Retrieves driver and vehicle records associated with the given Task record ID.
     * @param taskRef The ID of the Task record to fetch related drivers and vehicles for.
     * @return A map containing two keys:
     *         - 'drivers': List of SR_Driver__c records
     *         - 'vehicles': List of SR_Vehicle__c records
     * @throws AuraHandledException if the provided taskRef is blank or null.
     */
    @AuraEnabled(cacheable=true)
    public static Map<String, List<sObject>> getRelatedDriversAndVehicles(Id taskRef) {
        if (String.isBlank(taskRef)) {
            throw new AuraHandledException('Task reference ID is required.');
        }

        // Query Drivers linked by Related_Task__c
        List<SR_Driver__c> drivers = [
            SELECT Id, First_Name__c, Last_Name__c, Date_of_Birth__c, 
                   License_Number__c, Licensed_Date__c 
            FROM SR_Driver__c
            WHERE Related_Task__c = :taskRef
        ];

        // Query Vehicles linked by Related_Task__c
        List<SR_Vehicle__c> vehicles = [
            SELECT Id, VIN__c, Year__c, Make__c, Model__c
            FROM SR_Vehicle__c
            WHERE Related_Task__c = :taskRef
        ];

        return new Map<String, List<sObject>> {
            'drivers' => drivers,
            'vehicles' => vehicles
        };
    }
}