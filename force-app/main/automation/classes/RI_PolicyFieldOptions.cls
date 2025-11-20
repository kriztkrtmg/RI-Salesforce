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
            'VRNA__Carrier_Business_Type__c'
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
