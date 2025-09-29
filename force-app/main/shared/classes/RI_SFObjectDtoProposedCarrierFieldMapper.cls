/**
 * @description Utility class for mapping RI_SFObjectDTO.ProposedCarrierDTO objects to Salesforce Proposed_Carrier__c records.
 *              Provides field mapping functionality to convert DTO field names to their corresponding
 *              Salesforce field API names and populate Proposed Carrier records for DML operations.
 */
public class RI_SFObjectDtoProposedCarrierFieldMapper {
    /**
     * @description Field mapping configuration for ProposedCarrierDTO to Proposed_Carrier__c object.
     * Maps RI_SFObjectDTO.ProposedCarrierDTO field names to their corresponding Salesforce field API names.
     */
    private static final Map<String, String> FIELD_MAP = new Map<String, String>{
        'carrierAccountId' => 'Carrier_Name__c',
        'billingCompanyId' => 'Billing_Company__c',
        'policyId' => 'Policy__c',
        'policyTerm' => 'Policy_Term__c',
        'premium' => 'Premium__c',
        'source' => 'Source__c',
        'status' => 'Status__c'
    };

    /**
     * @description Converts an ProposedCarrierDTO object into an Proposed_Carrier__c Salesforce record.
     *              Maps DTO fields to their corresponding Salesforce field names using the
     *              FIELD_MAP configuration. Only non-null and non-empty values are mapped.
     * @param data The ProposedCarrierDTO object containing proposed carrier information to be converted
     * @return Proposed_Carrier__c A populated Proposed_Carrier__c record ready for DML operations
     */
    public static Proposed_Carrier__c doMap(RI_SFObjectDTO.ProposedCarrierDTO data) {
        Proposed_Carrier__c record = new Proposed_Carrier__c();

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
     * @description Helper method to retrieve the field value from the ProposedCarrierDTO object.
     * @param data The ProposedCarrierDTO object containing proposed carrier information
     * @param fieldKey The field key to retrieve the value for
     * @return Object The field value for the given field key
     */
    private static Object getFieldValue(RI_SFObjectDTO.ProposedCarrierDTO data, String fieldKey) {
        switch on fieldKey {
            when 'carrierAccountId' {
                return data.carrierAccountId;
            }
            when 'billingCompanyId' {
                return data.billingCompanyId;
            }
            when 'policyId' {
                return data.policyId;
            }
            when 'policyTerm' {
                return data.policyTerm;
            }
            when 'premium' {
                return data.premium;
            }
            when 'source' {
                return data.source;
            }
            when 'status' {
                return data.status;
            }
            when else {
                return null;
            }
        }
    }
}
