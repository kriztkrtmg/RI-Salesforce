/**
 * @description Utility class for mapping property data from DTO objects to Salesforce Property__c records.
 *              This mapper handles the transformation of incoming property data from external systems
 *              to the appropriate Salesforce field structure.
 * @author Salesforce Development Team
 * @date Created
 */
public class RI_SFObjectDtoPropertyFieldMapper {
    /**
     * @description Static mapping configuration that defines the relationship between
     *              DTO property names and corresponding Salesforce custom field API names.
     *              This centralized mapping allows for easy maintenance and updates.
     */
    private static final Map<String, String> FIELD_MAP = new Map<String, String>{
        'propertyCity' => 'Property_City__c',
        'propertyCounty' => 'Property_County__c',
        'propertyStreet' => 'Property_Street__c',
        'propertyStateCode' => 'Property_State__c',
        'propertyPostalCode' => 'Property_Postal_Code__c'
    };

    /**
     * @description Maps property data from a PropertyDTO object to a Salesforce Property__c record.
     *              Only populates fields that have non-null, non-empty values in the source DTO.
     * @param data The PropertyDTO object containing the property information to be mapped
     * @return Property__c A new Property__c record with mapped field values
     * @throws None - Method handles null/empty values gracefully
     * @example
     * RI_SFObjectDTO.PropertyDTO propertyData = new RI_SFObjectDTO.PropertyDTO();
     * propertyData.propertyCity = 'San Francisco';
     * propertyData.propertyStateCode = 'CA';
     * Property__c mappedProperty = RI_SFObjectDtoPropertyFieldMapper.doMap(propertyData);
     */
    public static Property__c doMap(RI_SFObjectDTO.PropertyDTO data) {
        Property__c record = new Property__c();

        // Convert the DTO object to a map for dynamic field access
        // This approach allows us to iterate through fields programmatically
        Map<String, Object> fieldMap = (Map<String, Object>) JSON.deserializeUntyped(JSON.serialize(data));

        // Loop through all configured field mappings
        for (String fieldKey : FIELD_MAP.keySet()) {
            Object fieldValue = fieldMap.get(fieldKey);

            // Only map fields that contain actual data to avoid overwriting with null/empty values
            if (fieldValue != null && String.valueOf(fieldValue) != '') {
                String salesforceFieldName = FIELD_MAP.get(fieldKey);
                record.put(salesforceFieldName, fieldValue);
            }
        }

        return record;
    }
}
