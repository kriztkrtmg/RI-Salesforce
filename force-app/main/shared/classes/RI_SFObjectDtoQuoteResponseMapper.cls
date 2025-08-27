/**
 * @description Utility class for mapping Quote Response DTO objects to Salesforce Quote_Response__c records.
 *              Provides field mapping functionality to convert DTO field names to their corresponding
 *              Salesforce field API names and populate Quote Response records for DML operations.
 */
public class RI_SFObjectDtoQuoteResponseMapper {
    /**
     * @description Field mapping configuration for Quote Response DTO to Quote_Response__c object.
     *              Maps RI_SFObjectDTO.QuoteResponseDTO field names to their corresponding Salesforce field API names.
     */
    private static final Map<String, String> FIELD_MAP = new Map<String, String>{
        'policyId' => 'Policy_Id__c',
        'transactionId' => 'transactionId__c',
        'success' => 'Success__c',
        'source' => 'Source__c',
        'name' => 'Name',
        'failedReason' => 'Failed_Reasons__c',
        'carrierName' => 'Carrier_Name__c',
        'carrierCode' => 'CarrierCode__c',
        'status' => 'Status__c'
    };

    /**
     * @description Converts a QuoteResponseDTO object into a Quote_Response__c Salesforce record.
     *              Maps DTO fields to their corresponding Salesforce field names using the
     *              FIELD_MAP configuration. Only non-null and non-empty values are mapped.
     * @param data The QuoteResponseDTO object containing quote response information to be converted
     * @return Quote_Response__c A populated Quote Response record ready for DML operations
     */
    public static Quote_Response__c doMap(RI_SFObjectDTO.QuoteResponseDTO data) {
        Quote_Response__c record = new Quote_Response__c();

        // Loop through all keys in FIELD_MAP
        for (String fieldKey : FIELD_MAP.keySet()) {
            String salesforceFieldName = FIELD_MAP.get(fieldKey);
            Object fieldValue = getFieldValue(data, fieldKey);

            // Check if field value exists and is not null/empty
            if (fieldValue != null && String.valueOf(fieldValue) != '') {
                record.put(salesforceFieldName, fieldValue);
            }
        }
        return record;
    }

    /**
     * @description Helper method to extract field values from QuoteResponseDTO objects based on field key.
     *              Uses a switch statement to map field keys to their corresponding DTO properties.
     * @param data The QuoteResponseDTO object to extract values from
     * @param fieldKey The field key identifying which property to extract
     * @return Object The field value from the DTO, or null if the field key is not recognized
     */
    private static Object getFieldValue(RI_SFObjectDTO.QuoteResponseDTO data, String fieldKey) {
        switch on fieldKey {
            when 'policyId' {
                return data.policyId;
            }
            when 'transactionId' {
                return data.transactionId;
            }
            when 'success' {
                return data.success;
            }
            when 'source' {
                return data.source;
            }
            when 'name' {
                return data.name;
            }
            when 'failedReason' {
                return data.failedReason;
            }
            when 'carrierName' {
                return data.carrierName;
            }
            when 'carrierCode' {
                return data.carrierCode;
            }
            when else {
                return null;
            }
        }
    }
}
