public with sharing class RI_RelatedServiceRecordsController {
    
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