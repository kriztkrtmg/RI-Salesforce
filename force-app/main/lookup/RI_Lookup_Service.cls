/*
 * @description: This class is used to lookup the details of a policy
 * It builds request, validates request, uses RI_Lookup_APICallService to call the API
 * and persist the details in the Salesforce object
 *
 * @author: Sushant Babu Luitel
 * @modified: 2025-05-22
 */
public with sharing class RI_Lookup_Service {
    @AuraEnabled(cacheable=false)
    public static boolean lookupDetails(String policyId) {
        boolean lookupSuccess = false;
        try {
            // validate policy id and get policy object
            VRNA__Policy__c policy = getPolicy(policyId);

            if (policy == null || String.isNotBlank(policy.Lookup_Source__c)) {
                return false;
            }

            String policyType = policy.VRNA__Policy_Type__c;

            Logger.info('Proceeding with Lookup');
            if (policyType == 'Personal Auto') {
                lookupSuccess = proceedWithAutoLookup(policy);
            } else if (policyType == 'Homeowners' || policyType == 'Flood') {
                lookupSuccess = proceedWithHomeLookup(policy);
            }

            if (lookupSuccess && VRNA__Policy__c.sObjectType.getDescribe().isUpdateable()) {
                policy.Lookup_Source__c = 'FENRIS';
                update policy;
            }

            return lookupSuccess;
        } catch (Exception e) {
            Logger.error('Fenris Lookup Service Error: ' + e.getMessage());
        }
        Logger.saveLog();
        return lookupSuccess;
    }

    // validate policy id and return policy object
    private static VRNA__Policy__c getPolicy(String policyId) {
        if (String.isBlank(policyId)) {
            Logger.error('Policy ID cannot be blank');
            return null;
        }

        if (!VRNA__Policy__c.sObjectType.getDescribe().isAccessible()) {
            Logger.error('Policy is not accessible');
            return null;
        }
        VRNA__Policy__c policy = [
            SELECT
                Id,
                VRNA__Account__c,
                VRNA__Account__r.VRNA__First_Name__c,
                VRNA__Account__r.VRNA__Last_Name__c,
                VRNA__Account__r.VRNA__Birthdate__c,
                VRNA__Account__r.ShippingStreet,
                VRNA__Account__r.ShippingPostalCode,
                VRNA__Account__r.ShippingStateCode,
                VRNA__Account__r.ShippingCity,
                VRNA__Policy_Type__c,
                Lookup_Source__c
            FROM VRNA__Policy__c
            WHERE Id = :policyId AND VRNA__Account__c != NULL
        ];

        return policy;
    }

    public static boolean proceedWithAutoLookup(VRNA__Policy__c policy) {
        if (policy == null) {
            Logger.error('No Policy Passed');
            return false;
        }

        String street = safeGet(policy.VRNA__Account__r.ShippingStreet);
        String postal = safeGet(policy.VRNA__Account__r.ShippingPostalCode);
        String state = safeGet(policy.VRNA__Account__r.ShippingStateCode);
        String city = safeGet(policy.VRNA__Account__r.ShippingCity);
        String firstName = safeGet(policy.VRNA__Account__r.VRNA__First_Name__c);
        String lastName = safeGet(policy.VRNA__Account__r.VRNA__Last_Name__c);

        RI_Lookup_Auto_Prefill_Request_DTO request = new RI_Lookup_Auto_Prefill_Request_DTO();
        RI_Lookup_Auto_Prefill_Request_DTO.Address address = new RI_Lookup_Auto_Prefill_Request_DTO.Address();
        address.addressLine1 = street;
        address.city = city;
        address.state = state;
        address.zipCode = postal;

        RI_Lookup_Auto_Prefill_Request_DTO.Person person = new RI_Lookup_Auto_Prefill_Request_DTO.Person();
        person.firstName = firstName;
        person.lastName = lastName;

        request.person = person;
        request.address = address;

        request.validate();
        RI_Lookup_Auto_Prefill_Response_DTO response = RI_Lookup_APICallService.getAutoPrefill(request);
        persistAutoPrefillDetails(response, policy.VRNA__Account__c);
        return true;
    }

    // proceed with home lookup on Flood policy
    public static boolean proceedWithHomeLookup(VRNA__Policy__c policy) {
        if (policy == null) {
            Logger.error('No Policy Passed');
            return false;
        }

        String street = safeGet(policy.VRNA__Account__r.ShippingStreet);
        String postal = safeGet(policy.VRNA__Account__r.ShippingPostalCode);
        String state = safeGet(policy.VRNA__Account__r.ShippingStateCode);
        String city = safeGet(policy.VRNA__Account__r.ShippingCity);

        // generating propertyKey value to match with formula field Unique_Key__c
        String propertyKey = (street + postal + state).replace(' ', '');

        if (!Property__c.sObjectType.getDescribe().isAccessible()) {
            Logger.error('Property is not accessible');
            return false;
        }

        List<Property__c> properties = [
            SELECT Id, Account__c, Unique_Key__c, Lookup_Source__c
            FROM Property__c
            WHERE Account__c = :policy.VRNA__Account__c AND Unique_Key__c = :propertyKey
            ORDER BY CreatedDate DESC
            LIMIT 1
        ];

        Property__c property = properties.isEmpty() ? null : properties[0];

        if (property != null || String.isNotBlank(property.Lookup_Source__c)) {
            return false;
        }

        RI_Lookup_Property_Request_DTO request = new RI_Lookup_Property_Request_DTO();
        request.addressLine1 = street;
        request.city = city;
        request.state = state;
        request.zipCode = postal;

        request.validate();

        RI_Lookup_Property_Response_DTO response = RI_Lookup_APICallService.getPropertyDetails(request);
        return persistPropertyDetails(response, policy.VRNA__Account__c);
    }

    // save the property details in object Property__c
    private static boolean persistPropertyDetails(RI_Lookup_Property_Response_DTO response, String accountId) {
        Logger.debug('persistPropertyDetails: ' + response);

        // check for non null
        if (response == null) {
            Logger.error('Response cannot be null');
            return false;
        }

        Property__c property = createPropertyObject(response, accountId);
        if (Property__c.sObjectType.getDescribe().isCreateable()) {
            insert property;
            return true;
        } else {
            return false;
        }
    }

    public static Property__c createPropertyObject(RI_Lookup_Property_Response_DTO response, String accountId) {
        Property__c property = new Property__c();
        property.Account__c = accountId;

        assignIfNotBlankToField(response.dwellUse, property, 'Dwell_Use__c');
        assignIfNotBlankToField(response.basementType, property, 'Basement_Type__c');

        assignIfNotBlankToField(response.airConditioningType, property, 'Air_Conditioning_Type__c');
        assignIfNotNullToField(response.totalArea, property, 'Total_Area__c');
        assignIfNotBlankToField(response.buildingCondition, property, 'Building_Condition__c');
        assignIfNotBlankToField(response.buildingQuality, property, 'Building_Quality__c');
        assignIfNotBlankToField(response.garageType, property, 'Garage_Type__c');
        assignIfNotNullToField(response.numberOfGarageSpaces, property, 'Number_of_Garage_Spaces__c');
        assignIfNotNullToField(response.lotSize, property, 'Lot_Size__c');
        assignIfNotNullToField(response.numberOfFullBaths, property, 'Number_of_Full_Baths__c');
        assignIfNotNullToField(response.numberOfHalfBaths, property, 'Number_of_Half_Baths__c');
        assignIfNotNullToField(response.numberOfBedrooms, property, 'Number_of_Bed_Rooms__c');
        assignIfNotNullToField(response.numberOfRooms, property, 'Number_of_Rooms__c');
        assignIfNotBlankToField(response.numberOfStories, property, 'Number_of_Stories__c');
        assignIfNotBlankToField(response.swimmingPoolType, property, 'Swimming_Pool_Type__c');

        assignIfNotNullToField(response.yearBuilt, property, 'Year_Built__c');

        assignIfNotBlankToField(response.roofShapeType, property, 'Roof_Shape_Type__c');
        assignIfNotBlankToField(response.roofMaterialType, property, 'Roof_Material_Type__c');

        assignIfNotBlankToField(response.primaryHeatSource, property, 'Primary_Heat_Source__c');
        assignIfNotBlankToField(response.heatingFuelType, property, 'Heating_Fuel_Type__c');

        assignIfNotBlankToField(response.constructionType, property, 'Exterior_Wall_Material_Type__c');

        assignIfNotNullToField(response.unitNumber, property, 'Unit_Number__c');
        assignIfNotBlankToField(response.dwellingOccupancy, property, 'Dwelling_Occupancy__c');
        assignIfNotNullToField(response.numberOfOtherStructures, property, 'Number_of_Other_Structures__c');

        assignIfNotBlankToField(response.exteriorWallMaterialType, property, 'Exterior_Wall_Material_Type__c');
        assignIfNotBlankToField(response.foundationType, property, 'Foundation_Type__c');

        assignIfNotBlankToField(response.constructionStyle, property, 'Construction_Style__c');
        if (String.isNotBlank(response.lastSaleDate)) {
            property.Purchase_Date__c = parseToSFDate(response.lastSaleDate);
        }

        assignPropertyValues(response, property);
        assignMortgageDetails(response, property);

        property.Lookup_Source__c = 'FENRIS';
        return property;
    }

    private static void assignPropertyValues(RI_Lookup_Property_Response_DTO response, Property__c property) {
        assignIfNotBlankToField(response.assessorParcelNumber, property, 'Assessor_Parcel_Number__c');
        assignIfNotNullToField(response.estimatedMinimumMarketValue, property, 'Estimated_Minimum_Market_Value__c');
        assignIfNotNullToField(response.estimatedMaximumMarketValue, property, 'Estimated_Maximum_Market_Value__c');
        assignIfNotNullToField(response.landValue, property, 'Land_Value__c');
        assignIfNotNullToField(response.improvementValue, property, 'Improvement_Value__c');
        assignIfNotNullToField(response.assessmentYear, property, 'Assessment_Year__c');
        assignIfNotNullToField(response.assessedValue, property, 'Assessed_Value__c');
        assignIfNotNullToField(response.assessedMarketValue, property, 'Assessed_Market_Value__c');
        assignIfNotNullToField(response.lastSalePrice, property, 'Purchase_Amount__c');
    }

    private static void assignMortgageDetails(RI_Lookup_Property_Response_DTO response, Property__c property) {
        assignIfNotNullToField(response.mortgageLoanToValue, property, 'Mortgagee_Loan_To_Value__c');
        assignIfNotNullToField(response.mortgageBalance, property, 'Mortgagee_Balance__c');
        assignIfNotNullToField(response.mortgageTotalLienBalance, property, 'Mortgagee_Total_Lien_Balance__c');
        assignIfNotNullToField(response.mortgageLoanAmount, property, 'Mortgagee_Loan_Amount__c');
        assignIfNotBlankToField(response.mortgageFullName, property, 'Mortgagee_Full_Name__c');
        assignIfNotBlankToField(response.mortgageLoanType, property, 'Mortgagee_Loan_Type__c');
        assignIfNotBlankToField(response.mortgageTitleCompany, property, 'Mortgagee_Title_Company__c');
    }

    private static void persistAutoPrefillDetails(RI_Lookup_Auto_Prefill_Response_DTO response, String accountId) {
        Logger.debug('persistAutoPrefillDetails: ' + response);
        if (response == null) {
            return;
        }

        List<Driver__c> listDrivers = buildDriverRecord(response.drivers, accountId);
        checkDuplicateAndInsertDrivers(listDrivers, accountId);

        List<Vehicle__c> listVehicles = buildVehicleRecord(response.vehicles, accountId);
        checkDuplicateAndInsertVehicles(listVehicles, accountId);
    }

    //Check if drivers already exist with same first and last name and insert if not
    private static void checkDuplicateAndInsertDrivers(List<Driver__c> drivers, String accountId) {
        if (drivers.isEmpty() || !Driver__c.sObjectType.getDescribe().isCreateable()) {
            return;
        }

        // Build a set of first and last name combinations
        Set<String> firstNameLastNameSet = new Set<String>();
        for (Driver__c driver : drivers) {
            if (String.isNotBlank(driver.First_Name__c) && String.isNotBlank(driver.Last_Name__c)) {
                firstNameLastNameSet.add((driver.First_Name__c + ' ' + driver.Last_Name__c).toLowerCase());
            }
        }

        if (firstNameLastNameSet.isEmpty()) {
            return;
        }

        // Query existing drivers in SF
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

        // Filter new drivers to insert
        List<Driver__c> driversToInsert = new List<Driver__c>();
        for (Driver__c driver : drivers) {
            String fullName = (driver.First_Name__c + ' ' + driver.Last_Name__c).toLowerCase();
            if (!existingDriversMap.containsKey(fullName)) {
                driversToInsert.add(driver);
            }
        }

        // Insert only the non-duplicate drivers
        if (!driversToInsert.isEmpty()) {
            insert driversToInsert;
        }
    }

    //Check if vehicles already exist with same vin and insert if not
    private static void checkDuplicateAndInsertVehicles(List<Vehicle__c> listVehicles, String accountId) {
        if (listVehicles.isEmpty() || !Vehicle__c.sObjectType.getDescribe().isCreateable()) {
            return;
        }

        // Build a set of vin
        Set<String> vinSet = new Set<String>();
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

        Set<String> existingVins = new Set<String>();
        for (Vehicle__c existingVehicle : existingVehicles) {
            existingVins.add(existingVehicle.VIN__c);
        }

        // Filter new vehicles to insert
        List<Vehicle__c> vehiclesToInsert = new List<Vehicle__c>();
        for (Vehicle__c vehicle : listVehicles) {
            if (!existingVins.contains(vehicle.VIN__c)) {
                vehiclesToInsert.add(vehicle);
            }
        }

        // Insert only the non-duplicate vehicles
        if (!vehiclesToInsert.isEmpty()) {
            insert vehiclesToInsert;
        }
    }

    // build vehicle record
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

            assignMappedVehicleFields(vehicle, newVehicle);
            assignOwnerAndAddressFields(vehicle, newVehicle);
            newVehicle.Lookup_Source__c = 'FENRIS';
            listVehicles.add(newVehicle);
        }

        return listVehicles;
    }

    // assign mapped vehicle fields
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

    // build driver record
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

    private static Date parseToSFDate(String dateString) {
        if (String.isBlank(dateString)) {
            return null;
        }
        return Date.valueOf(dateString);
    }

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

    private static void assignIfNotNullToField(Object value, SObject obj, String fieldName) {
        if (value != null) {
            obj.put(fieldName, value);
        }
    }

    private static String safeGet(String value) {
        return String.isNotBlank(value) ? value : '';
    }
}
