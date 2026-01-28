/**
 * @description       : Controller for Renew Policy Modal Component
 * @author            : Ranjan Koirala
 * @group             : Renewal Pipeline
 * @last modified on  : 07-02-2025
 * @last modified by  : Ranjan Koirala
 **/
public with sharing class RI_RenewPolicyController {
    // Field mappings for data transformation
    private static final Map<String, String> FIELD_MAPPINGS = new Map<String, String>{
        'status' => 'VRNA__Status__c',
        'effectiveDate' => 'VRNA__Effective_Date__c',
        'expirationDate' => 'VRNA__Expiration_Date__c',
        'policyNumber' => 'VRNA__Policy_Number__c',
        'billingType' => 'VRNA__Billing_Type__c',
        'paymentType' => 'Payment_Type__c',
        'initialPremium' => 'VRNA__Initial_Premium_Amount__c',
        'initialAmountCollected' => 'Initial_Amount_Collected__c',
        'payMode' => 'Pay_Mode__c',
        'issuingCarrier' => 'VRNA__Issuing_Carrier__c',
        'billingCompany' => 'VRNA__Billing_Company__c',
        'policyTerm' => 'Policy_Term__c',
        'billingFrequency' => 'VRNA__Billing_Frequency__c',
        'offeredAutoPayDeclined' => 'Offered_Auto_Pay_Declined_by_insured__c',
        'detailedOperationsDescription' => 'Detailed_Operation_Descriptions__c',
        'agencyCode' => 'VRNA__Agency_Code__c',
        'uwContactId' => 'UW_Contact__c',
        'billedViaBroker' => 'Billed_Via_Broker__c',
        'riskAddressStreet' => 'Risk_Address__Street__s',
        'riskAddressCity' => 'Risk_Address__City__s',
        'riskAddressPostalCode' => 'Risk_Address__PostalCode__s',
        'riskAddressStateCode' => 'Risk_Address__StateCode__s',
        'bindingConsentProvided' => 'Binding_Consent_Provided__c'
    };

    // Field mappings for data transformation
    private static final Map<String, String> TYPE_MAPPINGS = new Map<String, String>{
        'status' => 'String',
        'effectiveDate' => 'Date',
        'expirationDate' => 'Date',
        'policyNumber' => 'String',
        'billingType' => 'String',
        'paymentType' => 'String',
        'initialPremium' => 'Decimal',
        'initialAmountCollected' => 'Decimal',
        'payMode' => 'String',
        'issuingCarrier' => 'String',
        'billingCompany' => 'String',
        'policyTerm' => 'String',
        'billingFrequency' => 'String',
        'offeredAutoPayDeclined' => 'String',
        'detailedOperationsDescription' => 'String',
        'agencyCode' => 'String',
        'uwContactId' => 'String',
        'billedViaBroker' => 'Boolean',
        'riskAddressStreet' => 'String',
        'riskAddressCity' => 'String',
        'riskAddressPostalCode' => 'String',
        'riskAddressStateCode' => 'String',
        'bindingConsentProvided' => 'Boolean'
    };

    /**
     * @description Gets detailed policy information for the renewal modal
     * @param policyId The ID of the policy to retrieve
     * @return VRNA__Policy__c The policy record with all necessary fields
     */
    @AuraEnabled(cacheable=true)
    public static VRNA__Policy__c getPolicyDetails(Id policyId) {
        VRNA__Policy__c policy = queryPolicyById(policyId);

        if (policy == null) {
            throwException('Error retrieving policy details.');
        }

        return policy;
    }

    /**
     * @description Updates a policy to Written (Sold) status with validation
     * @param policyId The ID of the policy to update
     * @param policyData Map containing the policy field values to update
     * @return String Success message
     */
    @AuraEnabled
    public static String updatePolicyToWrittenSold(Id policyId, Map<String, Object> policyData) {
        VRNA__Policy__c updatedPolicy = buildUpdatedPolicy(policyId, policyData);
        try {
            if (Schema.sObjectType.VRNA__Policy__c.isUpdateable()) {
                update updatedPolicy;
            }
        } catch (Exception e) {
            throwException('Error updating policy: ' + e.getMessage());
        }

        return 'Policy successfully renewed to Written (Sold)';
    }

    // Query Methods
    /**
     * @description Queries policy by ID with all necessary fields
     * @param policyId The policy ID
     * @return VRNA__Policy__c The policy record
     */
    @TestVisible
    private static VRNA__Policy__c queryPolicyById(Id policyId) {
        List<VRNA__Policy__c> policies = [
            SELECT
                Id,
                RecordTypeId,
                VRNA__Status__c,
                VRNA__Effective_Date__c,
                VRNA__Expiration_Date__c,
                VRNA__Policy_Number__c,
                VRNA__Billing_Type__c,
                VRNA__Initial_Premium_Amount__c,
                Initial_Amount_Collected__c,
                Payment_Type__c,
                Pay_Mode__c,
                VRNA__Issuing_Carrier__c,
                VRNA__Billing_Company__c,
                VRNA__Billing_Company__r.Name,
                Policy_Term__c,
                VRNA__Billing_Frequency__c,
                Offered_Auto_Pay_Declined_by_insured__c,
                VRNA__Department__c,
                Detailed_Operation_Descriptions__c,
                VRNA__Agency_Code__c,
                UW_Contact__c,
                Billed_Via_Broker__c,
                VRNA__Account__c,
                VRNA__Account__r.Business_NAICS_Code__c,
                VRNA__Account__r.Business_NAICS_Text__c,
                VRNA__Account__r.Business_NAICS_Code__r.NAICS_Code__c,
                VRNA__Account__r.Business_NAICS_Code__r.NAICS_Description__c,
                VRNA__Account__r.Business_NAICS_Code__r.NAICS_SIC__c,
                VRNA__Account__r.Business_NAICS_Code__r.Industry_Title__c
            FROM VRNA__Policy__c
            WHERE Id = :policyId
            LIMIT 1
        ];

        return policies.isEmpty() ? null : policies[0];
    }

    // Policy Building Methods

    /**
     * @description Builds the updated policy record
     * @param policyId The policy ID
     * @param policyData The data to update
     * @return VRNA__Policy__c The updated policy record
     */
    @TestVisible
    private static VRNA__Policy__c buildUpdatedPolicy(Id policyId, Map<String, Object> policyData) {
        VRNA__Policy__c updatedPolicy = new VRNA__Policy__c(Id = policyId);
        mapFields(updatedPolicy, policyData);

        return updatedPolicy;
    }

    /**
     * @description Maps the fields from the policy data to the policy record
     * @param policy The policy record to update
     * @param policyData The data to update
     */
    @TestVisible
    private static void mapFields(VRNA__Policy__c policy, Map<String, Object> policyData) {
        for (String key : FIELD_MAPPINGS.keySet()) {
            mapFieldIfPresent(policy, policyData, key);
        }
    }

    /**
     * @description Maps the field if it is present in the policy data
     * @param policy The policy record to update
     * @param policyData The data to update
     * @param key The key of the field to map
     */
    @TestVisible
    private static void mapFieldIfPresent(VRNA__Policy__c policy, Map<String, Object> policyData, String key) {
        if (!policyData.containsKey(key) || policyData.get(key) == null) {
            return;
        }

        String fieldType = (String) TYPE_MAPPINGS.get(key);
        String fieldApiName = (String) FIELD_MAPPINGS.get(key);
        Object value = policyData.get(key);

        if (fieldType == 'String') {
            mapStringField(policy, fieldApiName, value);
        } else if (fieldType == 'Decimal') {
            mapDecimalField(policy, fieldApiName, value);
        } else if (fieldType == 'Date') {
            mapDateField(policy, fieldApiName, value);
        } else if (fieldType == 'Boolean') {
            mapBooleanField(policy, fieldApiName, value);
        }
    }

    /**
     * @description Maps the string field to the policy record
     * @param sObj The policy record to update
     * @param fieldApi The field API name
     * @param value The value to map
     */
    @TestVisible
    private static void mapStringField(SObject sObj, String fieldApi, Object value) {
        sObj.put(fieldApi, String.valueOf(value));
    }

    /**
     * @description Maps the decimal field to the policy record
     * @param sObj The policy record to update
     * @param fieldApi The field API name
     * @param value The value to map
     */
    @TestVisible
    private static void mapDecimalField(SObject sObj, String fieldApi, Object value) {
        Decimal decimalValue;

        if (value instanceof Decimal || value instanceof Integer) {
            decimalValue = (Decimal) value;
        } else {
            decimalValue = Decimal.valueOf(String.valueOf(value));
        }

        sObj.put(fieldApi, decimalValue);
    }

    /**
     * @description Maps the date field to the policy record
     * @param sObj The policy record to update
     * @param fieldApi The field API name
     * @param value The value to map
     */
    @TestVisible
    private static void mapDateField(SObject sObj, String fieldApi, Object value) {
        if (value instanceof Date) {
            sObj.put(fieldApi, (Date) value);
            return;
        } else {
            Date parsedDate = Date.valueOf(String.valueOf(value));
            sObj.put(fieldApi, parsedDate);
        }
    }

    /**
     * @description Maps the boolean field to the policy record
     * @param sObj The policy record to update
     * @param fieldApi The field API name
     * @param value The value to map
     */
    @TestVisible
    private static void mapBooleanField(SObject sObj, String fieldApi, Object value) {
        Boolean booleanValue;
        if (value instanceof Boolean) {
            booleanValue = (Boolean) value;
        } else {
            booleanValue = Boolean.valueOf(String.valueOf(value));
        }
        sObj.put(fieldApi, booleanValue);
    }

    /**
     * @description
     * Helper method to throw consistent exceptions
     *
     * @param message - The error message
     * @throws AuraHandledException - with the provided message
     */
    private static void throwException(String message) {
        AuraHandledException e = new AuraHandledException(message);
        e.setMessage(message);
        throw e;
    }
}
