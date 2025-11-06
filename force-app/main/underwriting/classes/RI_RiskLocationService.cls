/**
 * @description Service for risk location operations.
 * Contains risk location logic extracted from RI_SubmitToUnderwriterHelper.
 */
@SuppressWarnings('PMD.ApexCRUDViolation')
public with sharing class RI_RiskLocationService {
    /**
     * @description Gets submission record for risk locations.
     * @param submissionId The submission ID.
     * @return The submission record.
     */
    public static Underwriting_Submission__c getSubmissionForRiskLocations(Id submissionId) {
        return [
            SELECT Id, Policy__c
            FROM Underwriting_Submission__c
            WHERE Id = :submissionId
            LIMIT 1
        ];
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
     * @description Gets schedules for a policy.
     * @param policyId The policy ID.
     * @param premisesRecordTypeId The Premises record type ID.
     * @return List of schedule records.
     */
    public static List<VRNA__Schedule__c> getSchedulesForPolicy(Id policyId, Id premisesRecordTypeId) {
        return [
            SELECT
                Id,
                VRNA__Full_Name__c,
                VRNA__Address_Line_1__c,
                VRNA__City__c,
                VRNA__State__c,
                VRNA__Country__c,
                VRNA__Postal_Code__c
            FROM VRNA__Schedule__c
            WHERE VRNA__Policy__c = :policyId AND RecordTypeId = :premisesRecordTypeId
            ORDER BY CreatedDate ASC
        ];
    }

    /**
     * @description Converts schedule records to risk location maps.
     * @param schedules List of schedule records.
     * @return List of risk location maps.
     */
    public static List<Map<String, Object>> convertSchedulesToRiskLocations(List<VRNA__Schedule__c> schedules) {
        List<Map<String, Object>> riskLocations = new List<Map<String, Object>>();
        for (Integer i = 0; i < schedules.size(); i++) {
            VRNA__Schedule__c schedule = schedules[i];
            Map<String, Object> location = createRiskLocationMap(schedule, i + 1);
            riskLocations.add(location);
        }
        return riskLocations;
    }

    /**
     * @description Creates a risk location map from a schedule record.
     * @param schedule The schedule record.
     * @param locationNumber The location number.
     * @return Risk location map.
     */
    private static Map<String, Object> createRiskLocationMap(VRNA__Schedule__c schedule, Integer locationNumber) {
        Map<String, Object> location = new Map<String, Object>();
        location.put('id', schedule.Id);
        location.put('locationNumber', locationNumber);
        location.put('fullAddress', buildFullAddress(schedule));
        location.put('street', getStringValue(schedule.VRNA__Address_Line_1__c));
        location.put('city', getStringValue(schedule.VRNA__City__c));
        location.put('state', getStringValue(schedule.VRNA__State__c));
        location.put('country', getStringValue(schedule.VRNA__Country__c));
        location.put('postalCode', getStringValue(schedule.VRNA__Postal_Code__c));

        return location;
    }

    /**
     * @description Builds full address from schedule record.
     * @param schedule The schedule record.
     * @return Full address string.
     */
    private static String buildFullAddress(VRNA__Schedule__c schedule) {
        // If VRNA__Full_Name__c exists, use it
        if (String.isNotBlank(schedule.VRNA__Full_Name__c)) {
            return schedule.VRNA__Full_Name__c;
        }

        // Build from individual fields
        List<String> addressParts = new List<String>();

        String street = getStringValue(schedule.VRNA__Address_Line_1__c);
        String city = getStringValue(schedule.VRNA__City__c);
        String state = getStringValue(schedule.VRNA__State__c);
        String postalCode = getStringValue(schedule.VRNA__Postal_Code__c);
        String country = getStringValue(schedule.VRNA__Country__c);

        // Add non-blank parts to address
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
     * @description Gets premises schedules for a policy and converts them to maps.
     * @param policyId The policy ID.
     * @param premisesRecordTypeId The Premises record type ID.
     * @return List of premises maps.
     */
    @AuraEnabled(cacheable=true)
    public static List<Map<String, Object>> getSchedulesForPolicyLWC(Id policyId, Id premisesRecordTypeId) {
        List<VRNA__Schedule__c> schedules = getSchedulesForPolicy(policyId, premisesRecordTypeId);
        return convertSchedulesToRiskLocations(schedules);
    }

    /**
     * @description Gets the Premises record type ID for LWC.
     * @return The Premises record type ID.
     */
    @AuraEnabled(cacheable=true)
    public static Id getPremisesRecordTypeIdForLWC() {
        return getPremisesRecordTypeId();
    }

    /**
     * @description Safely converts a value to string.
     * @param value The value to convert.
     * @return String value or null.
     */
    private static String getStringValue(Object value) {
        if (value == null) {
            return null;
        }
        return String.valueOf(value);
    }
}
