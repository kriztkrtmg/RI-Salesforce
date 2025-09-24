/**
 * @description Helper class for RI_SubmissionService to reduce cyclomatic complexity.
 * Handles complex operations like risk location creation and data processing.
 */
public with sharing class RI_SubmissionServiceHelper {
    /**
     * @description Creates risk location records from submission data.
     * @param policy The policy record.
     * @param data The submission data containing risk locations.
     */
    public static void createRiskLocationRecords(VRNA__Policy__c policy, Map<String, Object> data) {
        if (policy == null || data == null) {
            return;
        }

        Object riskLocationsObj = data.get('riskLocations');
        if (riskLocationsObj == null) {
            return;
        }

        List<Object> riskLocations = getRiskLocationsList(riskLocationsObj);
        if (riskLocations.isEmpty()) {
            return;
        }

        Id premisesRecordTypeId = getPremisesRecordTypeId();
        List<VRNA__Schedule__c> schedulesToInsert = createScheduleRecords(riskLocations, policy, premisesRecordTypeId);

        if (!schedulesToInsert.isEmpty()) {
            if (Schema.sObjectType.VRNA__Schedule__c.isCreateable()) {
                insert schedulesToInsert;
            }
        }
    }

    /**
     * @description Gets the list of risk locations from the data object.
     * @param riskLocationsObj The risk locations object.
     * @return List of risk location objects.
     */
    public static List<Object> getRiskLocationsList(Object riskLocationsObj) {
        if (riskLocationsObj instanceof List<Object>) {
            return (List<Object>) riskLocationsObj;
        }
        return new List<Object>();
    }

    /**
     * @description Gets the Premises record type ID.
     * @return The Premises record type ID.
     */
    public static Id getPremisesRecordTypeId() {
        Map<String, Schema.RecordTypeInfo> recordTypeMap = Schema.sObjectType.VRNA__Schedule__c.getRecordTypeInfosByName();
        if (!recordTypeMap.containsKey('Premises')) {
            throw new RI_SubmitToUnderwriterException('Premises record type not found for VRNA__Schedule__c');
        }
        return recordTypeMap.get('Premises').getRecordTypeId();
    }

    /**
     * @description Creates Schedule records from risk location data.
     * @param riskLocations List of risk location objects.
     * @param policy The policy record.
     * @param premisesRecordTypeId The Premises record type ID.
     * @return List of Schedule records to insert.
     */
    public static List<VRNA__Schedule__c> createScheduleRecords(
        List<Object> riskLocations,
        VRNA__Policy__c policy,
        Id premisesRecordTypeId
    ) {
        List<VRNA__Schedule__c> schedulesToInsert = new List<VRNA__Schedule__c>();

        for (Object locationObj : riskLocations) {
            Map<String, Object> location = convertLocationToMap(locationObj);
            VRNA__Schedule__c schedule = createScheduleRecord(location, policy, premisesRecordTypeId);
            schedulesToInsert.add(schedule);
        }

        return schedulesToInsert;
    }

    /**
     * @description Converts a location object to a map.
     * @param locationObj The location object to convert.
     * @return Map of location data.
     */
    public static Map<String, Object> convertLocationToMap(Object locationObj) {
        Map<String, Object> location = new Map<String, Object>();
        if (locationObj instanceof Map<String, Object>) {
            location = (Map<String, Object>) locationObj;
        } else if (locationObj instanceof Map<Object, Object>) {
            Map<Object, Object> tempMap = (Map<Object, Object>) locationObj;
            for (Object key : tempMap.keySet()) {
                location.put(String.valueOf(key), tempMap.get(key));
            }
        }
        return location;
    }

    /**
     * @description Creates a Schedule record from location data.
     * @param location Map of location data.
     * @param policy The policy record.
     * @param premisesRecordTypeId The Premises record type ID.
     * @return Schedule record.
     */
    public static VRNA__Schedule__c createScheduleRecord(
        Map<String, Object> location,
        VRNA__Policy__c policy,
        Id premisesRecordTypeId
    ) {
        VRNA__Schedule__c schedule = new VRNA__Schedule__c();
        schedule.RecordTypeId = premisesRecordTypeId;
        schedule.VRNA__Policy__c = policy.Id;
        schedule.VRNA__Account__c = policy.VRNA__Account__c;
        schedule.VRNA__Address_Line_1__c = getStringValue(location.get('street'));
        schedule.VRNA__City__c = getStringValue(location.get('city'));
        schedule.VRNA__State__c = getStringValue(location.get('state'));
        schedule.VRNA__Country__c = getStringValue(location.get('country'));
        schedule.VRNA__Postal_Code__c = getStringValue(location.get('postalCode'));
        schedule.VRNA__Full_Name__c = buildFullAddress(location);
        return schedule;
    }

    /**
     * @description Builds the full address string from location data.
     * @param location Map of location data.
     * @return Full address string.
     */
    public static String buildFullAddress(Map<String, Object> location) {
        List<String> addressParts = new List<String>();

        String street = getStringValue(location.get('street'));
        String city = getStringValue(location.get('city'));
        String state = getStringValue(location.get('state'));
        String postalCode = getStringValue(location.get('postalCode'));
        String country = getStringValue(location.get('country'));

        if (String.isNotBlank(street)) {
            addressParts.add(street);
        }
        if (String.isNotBlank(city)) {
            addressParts.add(city);
        }
        if (String.isNotBlank(state)) {
            addressParts.add(state);
        }
        if (String.isNotBlank(postalCode)) {
            addressParts.add(postalCode);
        }
        if (String.isNotBlank(country)) {
            addressParts.add(country);
        }

        return String.join(addressParts, ', ');
    }

    /**
     * @description Safely converts a value to string.
     * @param obj The object to convert.
     * @return String value or null.
     */
    public static String getStringValue(Object obj) {
        if (obj == null) {
            return null;
        }
        return String.valueOf(obj);
    }
}
