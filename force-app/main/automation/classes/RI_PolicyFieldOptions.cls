/**
 * @description Contains Policy field options for automation condition builder
 * @author Binod Mishra
 * @date 2025
 */
public with sharing class RI_PolicyFieldOptions extends RI_FieldOptionsBase {
    /**
     * @description Returns the list of Policy fields allowed in condition builder
     * @return List<String> List of field API names
     */
    public static List<String> getFieldNames() {
        return new List<String>{
            'VRNA__Status__c',
            'VRNA__House__c',
            'VRNA__Effective_Date__c',
            'VRNA__Expiration_Date__c',
            'VRNA__Primary_Producer__c',
            'VRNA__AM__c',
            'VRNA__Policy_Type__c',
            'VRNA__Department__c',
            'VRNA__Branch__c',
            'VRNA__Agency__c',
            'RecordTypeId',
            'VRNA__Policy_Issuing_State_picklist__c',
            'VRNA__Cancellation_Date__c',
            'VRNA__Account__c',
            'Account_Tier__c',
            'VRNA__Target_Premium__c',
            'VRNA__Initial_Premium_Amount__c',
            'VRNA__Date_First_Written__c',
            'VRNA__Agency_Business_Type__c',
            'VRNA__Carrier_Business_Type__c',
            'VRNA__Billing_Type__c',
            'Payment_Type__c',
            'CCV_Policy__c',
            // Superseded By Policy fields
            'VRNA__Superseded_By__r.Name',
            'VRNA__Superseded_By__r.VRNA__Agency_Code__c',
            'VRNA__Superseded_By__r.VRNA__Annualized_Premium__c',
            'VRNA__Superseded_By__r.VRNA__Billing_Type__c',
            'VRNA__Superseded_By__r.VRNA__Branch__c',
            'VRNA__Superseded_By__r.VRNA__Department__c',
            'VRNA__Superseded_By__r.VRNA__Effective_Date__c',
            'VRNA__Superseded_By__r.VRNA__Expiration_Date__c',
            'VRNA__Superseded_By__r.VRNA__Initial_Premium_Amount__c',
            'VRNA__Superseded_By__r.VRNA__Policy_Issuing_State_picklist__c',
            'VRNA__Superseded_By__r.VRNA__Policy_Number__c',
            'VRNA__Superseded_By__r.VRNA__Status__c',
            'VRNA__Superseded_By__r.RecordTypeId',
            'VRNA__Superseded_By__r.Payment_Type__c',
            'VRNA__Superseded_By__r.CCV_Policy__c'
        };
    }

    /**
     * @description Returns a curated list of fields for Policy object for building conditions
     * @return List<Map<String, Object>> List of field options for Policy object
     */
    public static List<Map<String, Object>> getFieldOptions() {
        return getFieldOptions('VRNA__Policy__c', getFieldNames(), 'RI_PolicyFieldOptions');
    }
}
