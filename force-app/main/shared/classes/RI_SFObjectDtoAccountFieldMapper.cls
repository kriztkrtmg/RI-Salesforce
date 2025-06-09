/**
 * @description Utility class for mapping RI_SFObjectDTO.AccountDTO objects to Salesforce Account records.
 *              Provides field mapping functionality to convert DTO field names to their corresponding
 *              Salesforce field API names and populate Account records for DML operations.
 */
public class RI_SFObjectDtoAccountFieldMapper {
    /**
     * @description Field mapping configuration for Account DTO to Account object.
     * Maps RI_SFObjectDTO.AccountDTO field names to their corresponding Salesforce field API names.
     */
    private static final Map<String, String> FIELD_MAP = new Map<String, String>{
        'dateOfBirth' => 'VRNA__Birthdate__c',
        'gender' => 'VRNA__Gender__c',
        'cellPhone' => 'VRNA__Cell_Phone__c'
    };

    /**
     * @description Converts an AccountDTO object into an Account Salesforce record.
     *              Maps DTO fields to their corresponding Salesforce field names using the
     *              FIELD_MAP configuration. Only non-null and non-empty values are mapped.
     * @param data The AccountDTO object containing account information to be converted
     * @return Account A populated Account record ready for DML operations
     */
    public static Account doMap(RI_SFObjectDTO.AccountDTO data) {
        Account record = new Account();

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
     * @description Helper method to extract field values from AccountDTO objects based on field key.
     * Uses a switch statement to map field keys to their corresponding DTO properties.
     * @param data The AccountDTO object to extract values from
     * @param fieldKey The field key identifying which property to extract
     * @return Object The field value from the DTO, or null if the field key is not recognized
     */
    private static Object getFieldValue(RI_SFObjectDTO.AccountDTO data, String fieldKey) {
        switch on fieldKey {
            when 'dateOfBirth' {
                return data.dateOfBirth;
            }
            when 'gender' {
                return data.gender;
            }
            when 'cellPhone' {
                return data.cellPhone;
            }
            when else {
                return null;
            }
        }
    }
}
