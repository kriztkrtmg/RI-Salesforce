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
        'legacyPolicyId' => 'Legacy_PolicyId__c',
        'effectiveDate' => 'VRNA__Effective_Date__c',
        'expirationDate' => 'VRNA__Expiration_Date__c',
        'policyNumber' => 'VRNA__Policy_Number__c',
        'policyType' => 'VRNA__Policy_Type__c',
        'policyDepartment' => 'VRNA__Department__c',
        'policyTerm' => 'Policy_Term__c',
        'policyRiskState' => 'VRNA__Policy_Issuing_State_picklist__c',
        'initialPremium' => 'VRNA__Initial_Premium_Amount__c',
        'status' => 'VRNA__Status__c',
        'issuingCarrier' => 'VRNA__Issuing_Carrier__c',
        'billingCompany' => 'VRNA__Billing_Company__c',
        'dateSold' => 'VRNA__Date_Sold__c',
        'paymentMethod' => 'Payment_Type__c',
        'payMode' => 'Pay_Mode__c',
        'billingType' => 'VRNA__Billing_Type__c',
        'billingFrequency' => 'VRNA__Billing_Frequency__c',
        'riskAddressStreet' => 'Risk_Address__Street__s',
        'riskAddressStateCode' => 'Risk_Address__StateCode__s',
        'riskAddressCity' => 'Risk_Address__City__s',
        'riskAddressPostalCode' => 'Risk_Address__PostalCode__s',
        'riskAddressCountryCode' => 'Risk_Address__CountryCode__s',
        'agencyName' => 'VRNA__Agency__c',
        'branchName' => 'VRNA__Branch__c'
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
     * @description Helper method to extract field values from PolicyDTO objects based on field key.
     *              Uses a switch statement to map field keys to their corresponding DTO properties.
     * @param data The PolicyDTO object to extract values from
     * @param fieldKey The field key identifying which property to extract
     * @return Object The field value from the DTO, or null if the field key is not recognized
     */
    private static Object getFieldValue(RI_SFObjectDTO.PolicyDTO data, String fieldKey) {
        switch on fieldKey {
            when 'legacyPolicyId' {
                return data.legacyPolicyId;
            }
            when 'effectiveDate' {
                return data.effectiveDate;
            }
            when 'expirationDate' {
                return data.expirationDate;
            }
            when 'policyNumber' {
                return data.policyNumber;
            }
            when 'policyType' {
                return data.policyType;
            }
            when 'policyDepartment' {
                return data.policyDepartment;
            }
            when 'policyTerm' {
                return data.policyTerm;
            }
            when 'policyRiskState' {
                return data.policyRiskState;
            }
            when 'initialPremium' {
                return data.initialPremium;
            }
            when 'status' {
                return data.status;
            }
            when 'issuingCarrier' {
                return data.issuingCarrier;
            }
            when 'billingCompany' {
                return data.billingCompany;
            }
            when 'dateSold' {
                return data.dateSold;
            }
            when 'paymentMethod' {
                return data.paymentMethod;
            }
            when 'payMode' {
                return data.payMode;
            }
            when 'billingType' {
                return data.billingType;
            }
            when 'billingFrequency' {
                return data.billingFrequency;
            }
            when 'riskAddressStreet' {
                return data.riskAddressStreet;
            }
            when 'riskAddressStateCode' {
                return data.riskAddressStateCode;
            }
            when 'riskAddressCity' {
                return data.riskAddressCity;
            }
            when 'riskAddressPostalCode' {
                return data.riskAddressPostalCode;
            }
            when 'riskAddressCountryCode' {
                return data.riskAddressCountryCode;
            }
            when 'agencyName' {
                return data.agencyName;
            }
            when 'branchName' {
                return data.branchName;
            }
            when else {
                return null;
            }
        }
    }
}
