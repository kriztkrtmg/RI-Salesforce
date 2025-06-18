/**
 * @description Utility class for managing Property__c records and their associated Location Schedule records
 *              in the Quote Rush process. Handles creation, updating, and relationship management
 *              between Property records and Veruna PL Schedule records.
 */
public with sharing class RI_QuoteRushPropertyAsset {
    private static final Id LOCATION_RECORDTYPE_ID = Schema.SObjectType.VRNA__PL_Schedule__c.getRecordTypeInfosByName()
        .get('Locations')
        .getRecordTypeId();

    /**
     * @description Creates a new Property record or updates an existing one, and ensures
     *              a corresponding Location Schedule record exists
     * @param propertyRecord The Property__c record to create or update
     * @param params The LeadInfoWrapper containing account and policy information
     * @throws SecurityException if user lacks required permissions
     * @throws DmlException if database operations fail
     */
    public static void createOrUpdate(Property__c propertyRecord, RI_QuoteRushDTO.LeadInfoWrapper params) {
        // Validate input parameters
        if (propertyRecord == null) {
            return;
        }
        if (params == null || params.accountId == null || params.policyId == null) {
            return;
        }

        // Check object and field accessibility
        validatePropertyAccessibility();

        String propertyKey = constructPropertyKey(propertyRecord);
        List<Property__c> properties = getExistingPropertyRecords(params.accountId, propertyKey);

        if (properties.isEmpty()) {
            propertyRecord.Lookup_Source__c = 'QuoteRush';
            insert propertyRecord;
            createLocationSchedule(propertyRecord, params.policyId);
        } else {
            propertyRecord.Id = properties[0].Id;
            update propertyRecord;
            createLocationSchedule(propertyRecord, params.policyId);
        }
    }

    /**
     * @description Constructs a unique property key by concatenating street, postal code, and state
     *              while removing spaces to match the formula field Unique_Key__c
     * @param record The Property__c record to construct the key for
     * @return String The constructed property key
     */
    private static String constructPropertyKey(Property__c record) {
        if (record == null) {
            return '';
        }

        // Build propertyKey with null-safe string concatenation
        String street = record.Property_Street__c != null ? record.Property_Street__c : '';
        String postal = record.Property_Postal_Code__c != null ? record.Property_Postal_Code__c : '';
        String state = record.Property_State__c != null ? record.Property_State__c : '';
        // generating propertyKey value to match with formula field Unique_Key__c
        return (street + postal + state).replace(' ', '');
    }

    /**
     * @description Searches for existing Property records matching the given criteria
     * @param accountId The Account ID to search under
     * @param propertyKey The unique property key to match
     * @return List<Property__c> The existing Property record, or null if not found
     * @throws SecurityException if user lacks required permissions
     */
    private static List<Property__c> getExistingPropertyRecords(Id accountId, String propertyKey) {
        if (!Schema.sObjectType.Property__c.isAccessible()) {
            throw new SecurityException('Insufficient permissions to access Property records');
        }

        // Check field accessibility
        if (
            !Schema.sObjectType.Property__c.fields.Account__c.isAccessible() ||
            !Schema.sObjectType.Property__c.fields.Unique_Key__c.isAccessible()
        ) {
            throw new SecurityException('Insufficient permissions to access required Property fields');
        }

        List<Property__c> properties = [
            SELECT Id, Account__c, Unique_Key__c
            FROM Property__c
            WHERE Account__c = :accountId AND Unique_Key__c = :propertyKey
            ORDER BY CreatedDate DESC
            LIMIT 1
        ];

        return properties;
    }

    /**
     * @description Creates a Location Schedule record for the property if one doesn't already exist
     * @param property The Property__c record to create a schedule for
     * @param policyId The Veruna Policy ID to associate with the schedule
     * @throws SecurityException if user lacks required permissions
     * @throws DmlException if database operations fail
     */
    private static void createLocationSchedule(Property__c property, Id policyId) {
        if (property == null || policyId == null) {
            return;
        }

        // Check PL Schedule object and field accessibility
        validatePLScheduleAccessibility();

        List<VRNA__PL_Schedule__c> plSchedule = [
            SELECT Id, VRNA__Policy__c, PL_Property_Assets__c
            FROM VRNA__PL_Schedule__c
            WHERE
                RecordTypeId = :LOCATION_RECORDTYPE_ID
                AND VRNA__Policy__c = :policyId
                AND PL_Property_Assets__c = :property.Id
            ORDER BY CreatedDate DESC
            LIMIT 1
        ];

        if (plSchedule.isEmpty()) {
            VRNA__PL_Schedule__c propertySchedule = buildPropertySchedule(property, policyId);
            insert propertySchedule;
        }
    }

    /**
     * @description Builds a new VRNA__PL_Schedule__c record with property information
     * @param property The Property__c record to build the schedule from
     * @param policyId The Veruna Policy ID to associate with the schedule
     * @return VRNA__PL_Schedule__c The constructed schedule record
     */
    private static VRNA__PL_Schedule__c buildPropertySchedule(Property__c property, Id policyId) {
        VRNA__PL_Schedule__c propertySchedule = new VRNA__PL_Schedule__c();
        propertySchedule.RecordTypeId = LOCATION_RECORDTYPE_ID;
        propertySchedule.VRNA__Policy__c = policyId;
        propertySchedule.VRNA__Location_PhysicalAddress_PostalCode__c = property.Property_Postal_Code__c;
        propertySchedule.VRNA__Location_PhysicalAddress_CityName__c = property.Property_City__c;
        propertySchedule.VRNA__Country__c = property.Property_Country__c;
        propertySchedule.VRNA__Location_PhysicalAddress_CountyName__c = property.Property_County__c;
        propertySchedule.VRNA__Location_PhysicalAddress_LineOne__c = property.Property_Street__c;
        propertySchedule.VRNA__Location_PhysicalAddress_StateOrProvince__c = property.Property_State__c;
        propertySchedule.PL_Property_Assets__c = property.Id;
        return propertySchedule;
    }

    /**
     * @description Validates that the user has the necessary permissions to work with Property__c records
     * @throws SecurityException if user lacks required permissions
     */
    private static void validatePropertyAccessibility() {
        // Check object-level permissions
        if (
            !Schema.sObjectType.Property__c.isAccessible() ||
            !Schema.sObjectType.Property__c.isCreateable() ||
            !Schema.sObjectType.Property__c.isUpdateable()
        ) {
            throw new SecurityException('Insufficient permissions to create or update Property records');
        }

        // Check field-level permissions for fields used in the class
        List<String> requiredFields = new List<String>{
            'Property_Street__c',
            'Property_Postal_Code__c',
            'Property_State__c',
            'Property_City__c',
            'Property_Country__c',
            'Property_County__c',
            'Account__c',
            'Unique_Key__c'
        };

        for (String fieldName : requiredFields) {
            Schema.SObjectField field = Schema.sObjectType.Property__c.fields.getMap().get(fieldName);
            if (field != null && !field.getDescribe().isAccessible()) {
                throw new SecurityException('Insufficient permissions to access field: ' + fieldName);
            }
        }
    }

    /**
     * @description Validates that the user has the necessary permissions to work with VRNA__PL_Schedule__c records
     * @throws SecurityException if user lacks required permissions
     */
    private static void validatePLScheduleAccessibility() {
        // Check object-level permissions
        if (
            !Schema.sObjectType.VRNA__PL_Schedule__c.isAccessible() ||
            !Schema.sObjectType.VRNA__PL_Schedule__c.isCreateable()
        ) {
            throw new SecurityException('Insufficient permissions to create PL Schedule records');
        }

        // Check field-level permissions for fields used in the class
        List<String> requiredFields = new List<String>{
            'VRNA__Policy__c',
            'PL_Property_Assets__c',
            'VRNA__Location_PhysicalAddress_PostalCode__c',
            'VRNA__Location_PhysicalAddress_CityName__c',
            'VRNA__Country__c',
            'VRNA__Location_PhysicalAddress_CountyName__c',
            'VRNA__Location_PhysicalAddress_LineOne__c',
            'VRNA__Location_PhysicalAddress_StateOrProvince__c'
        };

        for (String fieldName : requiredFields) {
            Schema.SObjectField field = Schema.sObjectType.VRNA__PL_Schedule__c.fields.getMap().get(fieldName);
            if (field != null && !field.getDescribe().isAccessible()) {
                throw new SecurityException('Insufficient permissions to access PL Schedule field: ' + fieldName);
            }
        }
    }
}
