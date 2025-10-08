/**
 * @description RI_LookupPersistVehicleHelper
 * @author Sushant Babu Luitel
 * @date 2025-06-11
 */
public with sharing class RI_LookupPersistVehicleHelper {
    /**
     * @description persist vehicle details
     * @param response
     * @param accountId
     */
    public static void persistVehicleDetails(
        List<RI_Lookup_Auto_Prefill_Response_DTO.Vehicle> response,
        String accountId
    ) {
        List<Vehicle__c> listVehicles = buildVehicleRecord(response, accountId);
        updateAndInsertVehicles(listVehicles, accountId);
    }

    /**
     * @description build vehicle record
     * @param response
     * @param accountId
     * @return List<Vehicle__c>
     */
    private static List<Vehicle__c> buildVehicleRecord(
        List<RI_Lookup_Auto_Prefill_Response_DTO.Vehicle> response,
        String accountId
    ) {
        List<Vehicle__c> listVehicles = new List<Vehicle__c>();

        if (response == null || response.isEmpty()) {
            return listVehicles;
        }

        for (RI_Lookup_Auto_Prefill_Response_DTO.Vehicle vehicle : response) {
            if (vehicle == null) {
                continue;
            }

            Vehicle__c newVehicle = new Vehicle__c();
            newVehicle.Account__c = accountId;
            assignVehicleFields(vehicle, newVehicle);
            assignMappedVehicleFields(vehicle, newVehicle);
            assignOwnerAndAddressFields(vehicle, newVehicle);
            newVehicle.Lookup_Source__c = 'FENRIS';
            listVehicles.add(newVehicle);
        }

        return listVehicles;
    }

    /**
     * @description assign vehicle fields
     * @param vehicle
     * @param newVehicle
     */
    private static void assignVehicleFields(
        RI_Lookup_Auto_Prefill_Response_DTO.Vehicle vehicle,
        Vehicle__c newVehicle
    ) {
        assignIfNotNullToField(vehicle.confidence, newVehicle, 'Confidence__c');
        assignIfNotBlankToField(vehicle.year, newVehicle, 'Year__c');
        assignIfNotBlankToField(vehicle.make, newVehicle, 'Make__c');
        assignIfNotBlankToField(vehicle.model, newVehicle, 'Model__c');
        assignIfNotBlankToField(vehicle.vehicleUsageCode, newVehicle, 'Vehicle_Usage_Code__c');
        assignIfNotBlankToField(vehicle.fuelType, newVehicle, 'Fuel_Type__c');
        assignIfNotNullToField(vehicle.annualMileage, newVehicle, 'Annual_Mileage__c');
        assignIfNotNullToField(vehicle.marketValue, newVehicle, 'Market_Value__c');
        assignIfNotBlankToField(vehicle.vin, newVehicle, 'VIN__c');
        assignIfNotBlankToField(vehicle.vehicleColor, newVehicle, 'Vehicle_Color__c');
        assignIfNotBlankToField(vehicle.vehicleTrim, newVehicle, 'Vehicle_Trim__c');
        assignIfNotBlankToField(vehicle.registeredState, newVehicle, 'Registered_State__c');

        assignIfNotBlankToField(vehicle.plateType, newVehicle, 'Plate_Type__c');

        assignIfNotNullToField(vehicle.brandedTitleIndicator, newVehicle, 'Branded_Title_Indicator__c');
        assignIfNotNullToField(vehicle.newCostAmount, newVehicle, 'New_Cost_Amount__c');

        // assignIfNotNullToField(vehicle.price, newVehicle, 'Price__c');
        assignIfNotBlankToField(vehicle.driveSystem, newVehicle, 'Drive_System__c');

        assignIfNotBlankToField(vehicle.bodyType, newVehicle, 'Body_Type__c');

        assignIfNotBlankToField(vehicle.brandedTitleCode, newVehicle, 'Branded_Title_Code__c');
    }

    /**
     * @description assign mapped vehicle fields
     * @param vehicle
     * @param newVehicle
     */
    private static void assignMappedVehicleFields(
        RI_Lookup_Auto_Prefill_Response_DTO.Vehicle vehicle,
        Vehicle__c newVehicle
    ) {
        if (String.isNotBlank(vehicle.registrationEndDate)) {
            newVehicle.Registration_End_Date__c = parseToSFDate(vehicle.registrationEndDate);
        }
        if (vehicle.leaseIndicator != null && vehicle.leaseIndicator) {
            newVehicle.Ownership_Code__c = 'Leased';
        }
        assignIfNotBlankToField(vehicle.vinChangeIndicator, newVehicle, 'VIN_Change_Indicator__c');
        if (String.isNotBlank(vehicle.purchaseDate)) {
            newVehicle.Purchase_Date__c = parseToSFDate(vehicle.purchaseDate);
        }
    }

    /**
     * @description assign owner and address fields
     * @param vehicle
     * @param newVehicle
     */
    private static void assignOwnerAndAddressFields(
        RI_Lookup_Auto_Prefill_Response_DTO.Vehicle vehicle,
        Vehicle__c newVehicle
    ) {
        assignIfNotBlankToField(vehicle.addressType, newVehicle, 'Address_Type__c');
        assignIfNotBlankToField(vehicle.city, newVehicle, 'City__c');
        assignIfNotBlankToField(vehicle.state, newVehicle, 'State__c');
        assignIfNotBlankToField(vehicle.zipCode, newVehicle, 'Zip_Code__c');
        assignIfNotNullToField(vehicle.weight, newVehicle, 'Weight__c');
        assignIfNotBlankToField(vehicle.vehicleType, newVehicle, 'Vehicle_Type__c');
        assignIfNotBlankToField(vehicle.ownerFirstname, newVehicle, 'Owner_First_Name__c');
        assignIfNotBlankToField(vehicle.ownerLastname, newVehicle, 'Owner_Last_Name__c');
        assignIfNotBlankToField(vehicle.ownerBusinessName, newVehicle, 'Owner_Business_Name__c');
        assignIfNotBlankToField(vehicle.ownerBusinessEntityType, newVehicle, 'Owner_Business_Entity_Type__c');
        // assignIfNotBlankToField(vehicle.ownershipType, newVehicle, 'Ownership_Type__c');
    }

    /**
     * @description check if vehicles already exist with same vin and insert if not
     * @param listVehicles
     * @param accountId
     */
    private static void updateAndInsertVehicles(List<Vehicle__c> listVehicles, String accountId) {
        if (listVehicles.isEmpty() || !Schema.sObjectType.Vehicle__c.isCreateable()) {
            return;
        }

        Map<String, Vehicle__c> existingVehicles = getExistingVehicles(listVehicles, accountId);

        // Filter vehicles to insert and update
        List<Vehicle__c> vehiclesToInsert = new List<Vehicle__c>();
        List<Vehicle__c> vehiclesToUpdate = new List<Vehicle__c>();
        for (Vehicle__c vehicle : listVehicles) {
            if (!existingVehicles.containsKey(vehicle.VIN__c)) {
                vehiclesToInsert.add(vehicle);
            } else {
                vehicle.Id = existingVehicles.get(vehicle.VIN__c).Id;
                vehiclesToUpdate.add(vehicle);
            }
        }

        // Insert only the non-duplicate vehicles
        if (!vehiclesToInsert.isEmpty()) {
            insert vehiclesToInsert;
        }

        // Update vehicles if they exist
        if (!vehiclesToUpdate.isEmpty() && Schema.sObjectType.Vehicle__c.isUpdateable()) {
            update vehiclesToUpdate;
        }
    }

    /**
     * @description get existing vehicles
     * @param listVehicles
     * @param accountId
     * @return Map<String, Vehicle__c>
     */
    private static Map<String, Vehicle__c> getExistingVehicles(List<Vehicle__c> listVehicles, String accountId) {
        Map<String, Vehicle__c> existingVehicleMap = new Map<String, Vehicle__c>();
        Set<String> vinSet = new Set<String>();
        if (listVehicles.isEmpty()) {
            return existingVehicleMap;
        }

        for (Vehicle__c vehicle : listVehicles) {
            if (String.isNotBlank(vehicle.VIN__c)) {
                vinSet.add(vehicle.VIN__c);
            }
        }
        // Query existing vehicles in SF
        List<Vehicle__c> existingVehicles = [
            SELECT Id, VIN__c
            FROM Vehicle__c
            WHERE VIN__c IN :vinSet AND Account__c = :accountId
        ];
        for (Vehicle__c existingVehicle : existingVehicles) {
            existingVehicleMap.put(existingVehicle.VIN__c, existingVehicle);
        }
        return existingVehicleMap;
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
     * @description assign if not null to field
     * @param value
     * @param obj
     * @param fieldName
     */
    private static void assignIfNotNullToField(Object value, SObject obj, String fieldName) {
        if (value != null) {
            obj.put(fieldName, value);
        }
    }
}
