/**
 * @description Contains Account field options for automation condition builder
 * @author Binod Mishra
 * @date 2025
 */
public with sharing class RI_AccountFieldOptions extends RI_FieldOptionsBase {
    /**
     * @description Returns the list of Account fields allowed in condition builder
     * @return List<String> List of field API names
     */
    public static List<String> getFieldNames() {
        return new List<String>{
            'Name',
            'Type',
            'Industry',
            'BillingState',
            'BillingCity',
            'BillingPostalCode',
            'VRNA__Primary_Producer__c',
            'CL_Account_Manager__c',
            'Trucking_Account_Manager__c',
            'VRNA__Primary_EB_Producer__c',
            'RecordTypeId',
            'CreatedDate',
            'LastModifiedDate',
            'OwnerId',
            'Automated_Insured_Communication__c',
            'Branch__c',
            'Agency__c',
            'Customer_Tier__c',
            'VRNA__Referral_Source__c',
            'Lead_Source__c',
            'VIP_Account__c',
            'VRNA__Date_First_Policy_Written__c'
        };
    }

    /**
     * @description Returns a curated list of fields for Account object for building conditions
     * @return List<Map<String, Object>> List of field options for Account object
     */
    public static List<Map<String, Object>> getFieldOptions() {
        return getFieldOptions('Account', getFieldNames(), 'RI_AccountFieldOptions');
    }
}
