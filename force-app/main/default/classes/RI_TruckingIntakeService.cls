/**
 * @description       : Service class for trucking intake operations
 * @author            : Arijeet
 * @last modified on  : 05-06-2025
**/
public with sharing class RI_TruckingIntakeService {

    public class TruckingIntakeRequest {
        @AuraEnabled public Id accountId;
        @AuraEnabled public Map<String, Object> updatedFields;
        @AuraEnabled public List<Map<String, Object>> newVehicles;
        @AuraEnabled public List<Map<String, Object>> newDrivers;
    }

    /**
     * @description Fetches related vehicles and drivers for an account
     * @param accountId The ID of the account to fetch related records for
     * @return Map<String, List<SObject>> Map containing 'vehicles' and 'drivers' lists
     */
    @AuraEnabled
    public static Map<String, List<SObject>> getRelatedRecords(Id accountId) {
        Map<String, List<SObject>> result = new Map<String, List<SObject>>();
        
        // Query vehicles
        result.put('vehicles', [
            SELECT Id, Body_Type__c, Year__c, Make__c, Model__c, VIN__c
            // , Value__c
            FROM Vehicle__c
            WHERE Account__c = :accountId
        ]);
        
        // Query drivers
        result.put('drivers', [
            SELECT Id, Name, Date_of_Birth__c, Date_of_Hire__c, 
            Driver_License__c, State__c, Years_Experience__c
            FROM Driver__c
            WHERE Account__c = :accountId
        ]);
        
        return result;
    }

    /**
     * @description Updates an Account record with the provided fields
     * @param accountId The ID of the Account to update
     * @param updatedFields Map of field names to their new values
     * @throws AuraHandledException if user lacks update permissions
     */
    private static void updateAccount(Id accountId, Map<String, Object> updatedFields) {
        if (!Schema.sObjectType.Account.isUpdateable()) {
            throw new AuraHandledException('Insufficient permissions to update Account');
        }
        Account acc = new Account(Id = accountId);
        for (String key : updatedFields.keySet()) {
            acc.put(key, updatedFields.get(key));
        }
        update acc;
    }

    /**
     * @description Creates Vehicle records for the specified Account
     * @param accountId The ID of the Account to associate Vehicles with
     * @param vehicles List of maps containing Vehicle field values
     * @return Integer Number of Vehicles created
     * @throws AuraHandledException if user lacks create permissions
     */
    private static Integer createVehicles(Id accountId, List<Map<String, Object>> vehicles) {
        if (!Schema.sObjectType.Vehicle__c.isCreateable()) {
            throw new AuraHandledException('Insufficient permissions to create Vehicles');
        }
        List<Vehicle__c> vehiclesToInsert = new List<Vehicle__c>();
        for (Map<String, Object> v : vehicles) {
            Vehicle__c veh = new Vehicle__c(Account__c = accountId);
            for (String key : v.keySet()) {
                veh.put(key, v.get(key));
            }
            vehiclesToInsert.add(veh);
        }
        insert vehiclesToInsert;
        return vehiclesToInsert.size();
    }

    /**
     * @description Creates Driver records for the specified Account
     * @param accountId The ID of the Account to associate Drivers with
     * @param drivers List of maps containing Driver field values
     * @return Integer Number of Drivers created
     * @throws AuraHandledException if user lacks create permissions
     */
    private static Integer createDrivers(Id accountId, List<Map<String, Object>> drivers) {
        if (!Schema.sObjectType.Driver__c.isCreateable()) {
            throw new AuraHandledException('Insufficient permissions to create Drivers');
        }
        List<Driver__c> driversToInsert = new List<Driver__c>();
        for (Map<String, Object> d : drivers) {
            Driver__c drv = new Driver__c(Account__c = accountId);
            for (String key : d.keySet()) {
                drv.put(key, d.get(key));
            }
            driversToInsert.add(drv);
        }
        insert driversToInsert;
        return driversToInsert.size();
    }

    /**
     * @description Updates the Account if changed and inserts new Vehicles and Drivers
     * @param request The TruckingIntakeRequest containing accountId, updatedFields, newVehicles, and newDrivers
     * @return Map<String, Integer> with keys 'vehiclesAdded' and 'driversAdded'
     */
    @AuraEnabled
    public static Map<String, Integer> updateAccountAndAddRelated(TruckingIntakeRequest request) {
        Map<String, Integer> result = new Map<String, Integer>{'vehiclesAdded' => 0, 'driversAdded' => 0};
        
        if (request.updatedFields != null && !request.updatedFields.isEmpty()) {
            updateAccount(request.accountId, request.updatedFields);
        }

        if (!request.newVehicles.isEmpty()) {
            result.put('vehiclesAdded', createVehicles(request.accountId, request.newVehicles));
        }

        if (!request.newDrivers.isEmpty()) {
            result.put('driversAdded', createDrivers(request.accountId, request.newDrivers));
        }

        return result;
    }
} 