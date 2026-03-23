/**
 * @description Contains Policy Change (Change Request Endorsement) field options for automation condition builder.
 *             Where clause is applied to VRNA__Change_Request_Endorsement__c; communication uses the related Policy.
 * @author Renegade
 * @date 2025
 */
public with sharing class RI_ChangeRequestEndorsementFieldOptions extends RI_FieldOptionsBase {
    /**
     * @description Returns the list of Change Request Endorsement fields allowed in condition builder
     * @return List<String> List of field API names
     */
    public static List<String> getFieldNames() {
        return new List<String>{
            'Id',
            'Name',
            'VRNA__Policy__c',
            'VRNA__Status__c',
            'VRNA__Type__c',
            'VRNA__Endorsement_Effective_Date__c',
            'CreatedDate',
            'VRNA__Description__c',
            'VRNA__Cancellation_Reason__c',
            'VRNA__Cancellation_Method__c'
        };
    }

    /**
     * @description Returns field options for Policy Change object for building conditions
     * @return List<Map<String, Object>> List of field options
     */
    public static List<Map<String, Object>> getFieldOptions() {
        return getFieldOptions(
            'VRNA__Change_Request_Endorsement__c',
            getFieldNames(),
            'RI_ChangeRequestEndorsementFieldOptions'
        );
    }
}
