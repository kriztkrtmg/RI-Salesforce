/**
 * @description Utility class for mapping RI_SFObjectDTO.PolicyDTO objects to Salesforce VRNA__Policy__c records.
 *              Provides field mapping functionality to convert DTO field names to their corresponding
 *              Salesforce field API names and populate Policy records for DML operations.
 */
public class RI_SFObjectDtoPolicyFieldMapper {
    /**
     * @description Field mapping configuration for Policy DTO to VRNA__Policy__c object.
     *              Maps RI_SFObjectDTO.PolicyDTO field names to their corresponding Salesforce field API names.
     */
    private static final Map<String, String> FIELD_MAP = new Map<String, String>{
        'effectiveDate' => 'VRNA__Effective_Date__c',
        'expirationDate' => 'VRNA__Expiration_Date__c'
    };

    /**
     * @description Converts a PolicyDTO object into a VRNA__Policy__c Salesforce record.
     *              Maps DTO fields to their corresponding Salesforce field names using the
     *              FIELD_MAP configuration. Only non-null and non-empty values are mapped.
     * @param data The PolicyDTO object containing policy information to be converted
     * @return VRNA__Policy__c A populated Policy record ready for DML operations
     */
    public static VRNA__Policy__c doMap(RI_SFObjectDTO.PolicyDTO data) {
        VRNA__Policy__c record = new VRNA__Policy__c();

        // Loop through all keys in FIELD_MAP
        for (String fieldKey : FIELD_MAP.keySet()) {
            Object fieldValue = getFieldValue(data, fieldKey);

            // Check if field value exists and is not null/empty
            if (fieldValue != null && String.valueOf(fieldValue) != '') {
                String salesforceFieldName = FIELD_MAP.get(fieldKey);
                record.put(salesforceFieldName, fieldValue);
            }
        }
        return record;
    }

    /**
     * @description Helper method to extract field values from PolicyDTO objects based on field key.
     *              Uses a switch statement to map field keys to their corresponding DTO properties.
     * @param data The PolicyDTO object to extract values from
     * @param fieldKey The field key identifying which property to extract
     * @return Object The field value from the DTO, or null if the field key is not recognized
     */
    private static Object getFieldValue(RI_SFObjectDTO.PolicyDTO data, String fieldKey) {
        switch on fieldKey {
            when 'effectiveDate' {
                return data.effectiveDate;
            }
            when 'expirationDate' {
                return data.expirationDate;
            }
            when else {
                return null;
            }
        }
    }
}
