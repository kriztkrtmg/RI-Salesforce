/**
 * @description       : Service class for trucking intake operations
 * @author            : Arijeet
 * @last modified on  : 05-07-2025
**/
public with sharing class RI_TruckingIntakeService {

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
     * @throws AuraHandledException if user lacks update permissions or DML fails
     */
    private static void updateAccount(Id accountId, Map<String, Object> updatedFields) {
        if (!Schema.sObjectType.Account.isUpdateable()) {
            throw new AuraHandledException('Insufficient permissions to update Account');
        }
        Account acc = new Account(Id = accountId);
        Map<String, Schema.SObjectField> fieldMap = Schema.sObjectType.Account.fields.getMap();

        for (String key : updatedFields.keySet()) {
            Object value = updatedFields.get(key);
            if (value == null) {continue;}

            // Get field type
            Schema.DescribeFieldResult fieldDesc = fieldMap.get(key).getDescribe();
            Schema.DisplayType fieldType = fieldDesc.getType();

            // Convert value based on field type
            if (fieldType == Schema.DisplayType.DATE) {
                acc.put(key, Date.valueOf((String)value));
            } else if (fieldType == Schema.DisplayType.DATETIME) {
                acc.put(key, Datetime.valueOf((String)value));
            } else if (fieldType == Schema.DisplayType.INTEGER) {
                acc.put(key, Integer.valueOf((String)value));
            } else if (fieldType == Schema.DisplayType.DOUBLE || fieldType == Schema.DisplayType.CURRENCY || fieldType == Schema.DisplayType.PERCENT) {
                acc.put(key, Double.valueOf((String)value));
            } else {
                acc.put(key, value);
            }
        }
        try {
            update acc;
        } catch (DmlException e) {
            throw new AuraHandledException(e.getDmlMessage(0));
        }
    }

    /**
     * @description Creates Vehicle records for the specified Account
     * @param accountId The ID of the Account to associate Vehicles with
     * @param vehicles List of maps containing Vehicle field values
     * @return Integer Number of Vehicles created
     * @throws AuraHandledException if user lacks create permissions or DML fails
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
        try {
            insert vehiclesToInsert;
            return vehiclesToInsert.size();
        } catch (DmlException e) {
            throw new AuraHandledException(e.getDmlMessage(0));
        }
    }

    /**
     * @description Creates Driver records for the specified Account
     * @param accountId The ID of the Account to associate Drivers with
     * @param drivers List of maps containing Driver field values
     * @return Integer Number of Drivers created
     * @throws AuraHandledException if user lacks create permissions or DML fails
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
        try {
            insert driversToInsert;
            return driversToInsert.size();
        } catch (DmlException e) {
            throw new AuraHandledException(e.getDmlMessage(0));
        }
    }

    /**
     * @description Creates a new Policy for the specified Account
     * @param accountId The ID of the Account to associate the Policy with
     * @return Id of the created Policy, or null if not created
     * @throws AuraHandledException if DML fails
     */
    private static Id createPolicy(Id accountId) {
        if (!Schema.sObjectType.VRNA__Policy__c.isCreateable()) {
            throw new AuraHandledException('Insufficient permissions to create Policy');
        }
        try {
            VRNA__Policy__c policy = new VRNA__Policy__c(
                VRNA__Policy_Type__c = 'Truckers',
                VRNA__Status__c = 'Pre-Qualification',
                VRNA__Primary_Producer__c = UserInfo.getUserId(),
                VRNA__Account__c = accountId
            );
            insert policy;
            return policy.Id;
        } catch (DmlException e) {
            throw new AuraHandledException('Failed to create policy: ' + e.getDmlMessage(0));
        }
    }

    /**
     * @description Updates the Account if changed and inserts new Vehicles and Drivers, and creates a Policy if requested
     * @param accountId The ID of the Account to update
     * @param updatedFields Map of field names to their new values
     * @param newVehicles List of maps containing new Vehicle field values
     * @param newDrivers List of maps containing new Driver field values
     * @param addNewPolicy Boolean indicating if a new Policy should be created
     * @return Map<String, Object> with keys 'vehiclesAdded', 'driversAdded', 'policyCreated', 'policyId'
     * @throws AuraHandledException if any DML operation fails
     */
    @SuppressWarnings('PMD.ExcessiveParameterList')
    @AuraEnabled
    public static Map<String, Object> updateAccountAndAddRelated(
        Id accountId,
        Map<String, Object> updatedFields,
        List<Map<String, Object>> newVehicles,
        List<Map<String, Object>> newDrivers,
        Boolean addNewPolicy
    ) {
        Map<String, Object> result = new Map<String, Object>{'vehiclesAdded' => 0, 'driversAdded' => 0, 'policyCreated' => false, 'policyId' => null};
        
        try {
            if (updatedFields != null && !updatedFields.isEmpty()) {
                updateAccount(accountId, updatedFields);
            }

            if (newVehicles != null && !newVehicles.isEmpty()) {
                result.put('vehiclesAdded', createVehicles(accountId, newVehicles));
            }

            if (newDrivers != null && !newDrivers.isEmpty()) {
                result.put('driversAdded', createDrivers(accountId, newDrivers));
            }

            if (addNewPolicy == true) {
                Id policyId = createPolicy(accountId);
                result.put('policyCreated', true);
                result.put('policyId', policyId);
            }

            return result;
        } catch (AuraHandledException e) {
            throw e;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }
} 