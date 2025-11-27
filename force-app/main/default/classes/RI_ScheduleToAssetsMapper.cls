public class RI_ScheduleToAssetsMapper {
    /**
     * Maps the VRNA vehicle to a Vehicle object.
     * @param vrnaVehicle The VRNA vehicle record to be mapped.
     * @return A mapped Vehicle__c object.
     */
    public static Vehicle__c mapToVehicle(
        VRNA__PL_Vehicle__c vrnaVehicle,
        Id accountId,
        List<Field_Pairing__mdt> pairings
    ) {
        System.debug('Mapping VRNA vehicle to Vehicle object...');

        // Create a new Vehicle object
        Vehicle__c vehicle = new Vehicle__c();

        if (accountId != null) {
            vehicle.Account__c = accountId;
        } else {
            System.debug('Account not found...');
            return null;
        }

        System.debug('Vehicle field pairings: ' + pairings);

        // Loop through the field pairings and populate the vehicle object
        for (Field_Pairing__mdt pairing : pairings) {
            Object val = vrnaVehicle.get(pairing.Field_2__c);
            if (val != null) {
                // Convert the value and set the field in the vehicle object
                System.debug('Setting value for field: ' + pairing.Field_1__c + ' with value: ' + val);
                vehicle.put(pairing.Field_1__c, RI_ScheduleHelper.convertValue(val, pairing));
            }
        }

        if (vrnaVehicle.VRNA__Vehicle_UseCode__c != null) {
            vehicle.Vehicle_Usage_Code__c = RI_Schedule_Asset_PicklistAdapter.mapVehicleUsageForDriverObject(
                vrnaVehicle.VRNA__Vehicle_UseCode__c
            );
        }
        if (vrnaVehicle.VRNA__Vehicle_PurchaseDate__c != null) {
            vehicle.Purchase_Date__c = RI_Utils.convertStringMMYYYYToDate(vrnaVehicle.VRNA__Vehicle_PurchaseDate__c);
        }

        System.debug('Mapped vehicle: ' + vehicle);
        return vehicle;
    }

    /**
     * Maps the VRNA schedule to a Driver object.
     * @param schedule The VRNA schedule record to be mapped.
     * @return A mapped Driver__c object.
     */
    public static Driver__c mapToDriver(
        VRNA__PL_Schedule__c schedule,
        Id accountId,
        List<Field_Pairing__mdt> pairings
    ) {
        System.debug('Mapping VRNA schedule to Driver object...');

        // Create a new Driver object
        Driver__c driver = new Driver__c();

        if (accountId != null) {
            driver.Account__c = accountId;
        } else {
            System.debug('Account not found...');
            return null;
        }

        System.debug('Driver field pairings: ' + pairings);

        // Loop through the field pairings and populate the driver object
        for (Field_Pairing__mdt pairing : pairings) {
            Object val = schedule.get(pairing.Field_2__c);
            if (val != null) {
                // Convert the value and set the field in the driver object
                System.debug('Setting value for field: ' + pairing.Field_1__c + ' with value: ' + val);
                driver.put(pairing.Field_1__c, RI_ScheduleHelper.convertValue(val, pairing));
            }
        }

        if (schedule.VRNA__Driver_GenderCode__c != null) {
            System.debug('Gender map: ' + schedule.VRNA__Driver_GenderCode__c);
            driver.Gender__c = RI_Schedule_Asset_PicklistAdapter.mapGenderForDriverObject(
                schedule.VRNA__Driver_GenderCode__c
            );
        }
        if (schedule.VRNA__Driver_RelationshipCode__c != null) {
            System.debug('Driver relationship map: ' + schedule.VRNA__Driver_RelationshipCode__c);
            driver.Relationship_To__c = RI_Schedule_Asset_PicklistAdapter.mapRelationshipForDriverObject(
                schedule.VRNA__Driver_RelationshipCode__c
            );
        }
        if (schedule.VRNA__Marital_Status__c != null) {
            System.debug('Marital Status map: ' + schedule.VRNA__Marital_Status__c);
            driver.Marital_Status__c = RI_Schedule_Asset_PicklistAdapter.mapMaritalStatusForDriverObject(
                schedule.VRNA__Marital_Status__c
            );
        }
        if (schedule.VRNA__Driver_LicensedStateOrProvinceCode__c != null) {
            setDriverStateFromSchedule(driver, schedule);
        }
        return driver;
    }

    private static void setDriverStateFromSchedule(Driver__c driver, VRNA__PL_Schedule__c schedule) {
        // Map external state code to internal picklist value
        String mappedState = schedule.VRNA__Driver_LicensedStateOrProvinceCode__c;
        Schema.DescribeFieldResult describe = Driver__c.State__c.getDescribe();
        Boolean isAllowed = false;
        for (Schema.PicklistEntry entry : describe.getPicklistValues()) {
            if (entry.getValue() == mappedState) {
                isAllowed = true;
                break;
            }
        }

        if (isAllowed) {
            driver.State__c = mappedState;
        } else {
            driver.State__c = null;
        }
    }

    /**
     * Maps the VRNA schedule to a Property object.
     * @param schedule The VRNA schedule record to be mapped.
     * @return A mapped Property__c object.
     */
    public static Property__c mapToProperty(
        VRNA__PL_Schedule__c schedule,
        Id accountId,
        List<Field_Pairing__mdt> pairings
    ) {
        System.debug('Mapping VRNA schedule to Property object...');

        // Create a new Property object
        Property__c property = new Property__c();

        if (accountId != null) {
            property.Account__c = accountId;
        } else {
            System.debug('Account not found...');
            return null;
        }

        System.debug('Property field pairings: ' + pairings);

        // Loop through the field pairings and populate the property object
        for (Field_Pairing__mdt pairing : pairings) {
            Object val = schedule.get(pairing.Field_2__c);
            if (val != null) {
                // Convert the value and set the field in the property object
                System.debug('Setting value for field: ' + pairing.Field_1__c + ' with value: ' + val);
                property.put(pairing.Field_1__c, RI_ScheduleHelper.convertValue(val, pairing));
            }
        }

        System.debug('Mapped property: ' + property);
        return property;
    }
}
