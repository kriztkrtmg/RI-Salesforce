public with sharing class RI_Schedule_Asset_PicklistAdapter{
    static final Map<String, String> GENDER_MAP = new Map<String, String>{ 'M' => 'MALE', 'F' => 'FEMALE' };
    static final Map<String, String> VEHICLE_USAGE_MAP = new Map<String, String>{ 'A - Artisan Contractor' => 'ARTISAN', 'B - Business' => 'BUSINESS', 'C - Commute' => 'COMMUTE', 'F - Farm' => 'FARM', 'P - Pleasure' => 'PLEASURE' };
    static final Map<String, String> RELATIONSHIP_MAP = new Map<String, String>{ 'C - Child' => 'Child', 'E - Employee' => 'Employee', 'I - Insured' => 'Insured', 'P - Parent' => 'Parent', 'S - Spouse' => 'Spouse', 'SIB - Brother or Sister' => 'Brother/Sister' };
    static final Map<String, String> MARITAL_STATUS_MAP = new Map<String, String>{ 'S - Single' => 'SINGLE', 'M - Married' => 'MARRIED', 'D - Divorced' => 'DIVORCED', 'P -Separated' => 'SEPARATED', 'W - Widowed' => 'WIDOWED', 'C - Domestic Partner (unmarried)' => 'DOMESTICPARTNER', 'V - Civil Union / Registered Domestic Partner' => 'OTHER', 'F- Fiancé / Fiancée' => 'OTHER', 'U - Unknown' => 'OTHER', 'O - Other' => 'OTHER' };
    
    private static Map<String, String> reverseMap(Map<String, String> originalMap){
        Map<String, String> reversedMap = new Map<String, String>();

        for (String key : originalMap.keySet()){
            String value = originalMap.get(key);
            reversedMap.put(value, key);
        }

        return reversedMap;
    }

    /**
     * Maps gender code to label for driver object.
     * @param genderCode The gender code.
     * @return The corresponding label.
     */
    public static String mapGenderForDriverObject(String genderCode){
        return GENDER_MAP.get(genderCode);
    }

    /**
     * Reverse maps gender code to label for schedule object.
     * @param genderCode The gender code.
     * @return The corresponding label.
     */
    public static String mapGenderForScheduleObject(String genderCode){
        return reverseMap(GENDER_MAP).get(genderCode);
    }

    /**
     * Maps vehicle usage code to label for driver object.
     * @param vehicleUsageCode The vehicle usage code.
     * @return The corresponding label.
     */
    public static String mapVehicleUsageForDriverObject(String vehicleUsageCode){
        return VEHICLE_USAGE_MAP.get(vehicleUsageCode);
    }

    /**
     * Reverse maps vehicle usage code to label for schedule object.
     * @param vehicleUsageCode The vehicle usage code.
     * @return The corresponding label.
     */
    public static String mapVehicleUsageForScheduleObject(String vehicleUsageCode){
        return reverseMap(VEHICLE_USAGE_MAP).get(vehicleUsageCode);
    }

    /**
     * Maps relationship code to label for driver object.
     * @param relationshipCode The relationship code.
     * @return The corresponding label.
     */
    public static String mapRelationshipForDriverObject(String relationshipCode){
        return RELATIONSHIP_MAP.get(relationshipCode);
    }

    /**
     * Reverse maps relationship code to label for schedule object.
     * @param relationshipCode The relationship code.
     * @return The corresponding label.
     */
    public static String mapRelationshipForScheduleObject(String relationshipCode){
        return reverseMap(RELATIONSHIP_MAP).get(relationshipCode);
    }
    
    /**
     * Maps marital status code to label for schedule object.
     * @param maritalStatusCode The marital status code.
     * @return The corresponding label.
     */
    public static String mapMaritalStatusForDriverObject(String maritalStatusCode) {
        return MARITAL_STATUS_MAP.get(maritalStatusCode);
    }

    /**
     * Reverse maps marital status label to code for driver object.
     * @param maritalStatusLabel The marital status label.
     * @return The corresponding code.
     */
    public static String mapMaritalStatusForScheduleObject(String maritalStatusLabel) {
        return reverseMap(MARITAL_STATUS_MAP).get(maritalStatusLabel);
    }

}