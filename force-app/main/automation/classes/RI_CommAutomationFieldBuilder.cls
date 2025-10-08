/**
 * @description Helper class for building dynamic field lists
 *              Handles field collection and formatting for automation queries
 * @author Renegade
 */
public with sharing class RI_CommAutomationFieldBuilder {
    /**
     * @description Set of safe system fields that can be included in queries
     */
    private static final Set<String> SAFE_SYSTEM_FIELDS = new Set<String>{
        'Id',
        'Name',
        'CreatedDate',
        'LastModifiedDate',
        'LastActivityDate',
        'OwnerId',
        'IsDeleted',
        'AccountId',
        'Email',
        'Phone',
        'FirstName',
        'LastName',
        'Title',
        'Department',
        // Policy-specific fields that are commonly accessed
        'VRNA__Primary_Producer__c',
        'VRNA__Account_Manager__c',
        'VRNA__Account__c',
        'Customer_Service_Representative__c'
    };

    /**
     * @description Set of relationship fields that should be included in queries
     */
    private static final Set<String> POLICY_RELATIONSHIP_FIELDS = new Set<String>{
        'VRNA__Account__r.Name',
        'VRNA__Account__r.Id',
        'VRNA__Account__r.VRNA__Email__c',
        'VRNA__Account__r.Phone',
        'VRNA__Account__r.BillingStreet',
        'VRNA__Account__r.BillingCity',
        'VRNA__Account__r.BillingState',
        'VRNA__Account__r.BillingPostalCode',
        'VRNA__Account__r.BillingCountry',
        // User relationship fields for merge fields
        'VRNA__Primary_Producer__r.Id',
        'VRNA__Primary_Producer__r.Name',
        'VRNA__Primary_Producer__r.FirstName',
        'VRNA__Primary_Producer__r.LastName',
        'VRNA__Primary_Producer__r.Email',
        'VRNA__Primary_Producer__r.Phone',
        'VRNA__Primary_Producer__r.Title',
        'VRNA__Account_Manager__r.Id',
        'VRNA__Account_Manager__r.Name',
        'VRNA__Account_Manager__r.FirstName',
        'VRNA__Account_Manager__r.LastName',
        'VRNA__Account_Manager__r.Email',
        'VRNA__Account_Manager__r.Phone',
        'VRNA__Account_Manager__r.Title',
        'Customer_Service_Representative__r.Id',
        'Customer_Service_Representative__r.Name',
        'Customer_Service_Representative__r.FirstName',
        'Customer_Service_Representative__r.LastName',
        'Customer_Service_Representative__r.Email',
        'Customer_Service_Representative__r.Phone',
        'Customer_Service_Representative__r.Title'
    };

    /**
     * @description Dynamically builds a comma-separated list of all accessible fields for an object
     * @param objectName The API name of the object (e.g., 'User', 'Contact', 'VRNA__Policy__c')
     * @return String Comma-separated list of field names
     */
    public static String buildDynamicFieldList(String objectName) {
        try {
            Schema.SObjectType objectType = Schema.getGlobalDescribe().get(objectName);
            if (objectType == null) {
                Logger.warn('buildDynamicFieldList: Unknown object: ' + objectName);
                return 'Id';
            }

            Map<String, Schema.SObjectField> fieldMap = objectType.getDescribe().fields.getMap();
            Set<String> fieldNames = collectAccessibleFields(fieldMap);

            // Add relationship fields for Policy objects
            if (objectName == 'VRNA__Policy__c') {
                fieldNames.addAll(POLICY_RELATIONSHIP_FIELDS);
            }

            return formatFieldList(fieldNames);
        } catch (Exception e) {
            Logger.warn('buildDynamicFieldList: Error getting fields for ' + objectName + ': ' + e.getMessage());
            return 'Id';
        }
    }

    /**
     * @description Collects accessible field names from field map
     * @param fieldMap Map of field names to Schema.SObjectField
     * @return Set<String> Set of accessible field names
     */
    private static Set<String> collectAccessibleFields(Map<String, Schema.SObjectField> fieldMap) {
        Set<String> fieldNames = new Set<String>();

        for (String fieldName : fieldMap.keySet()) {
            Schema.SObjectField field = fieldMap.get(fieldName);
            Schema.DescribeFieldResult fieldDescribe = field.getDescribe();

            if (!fieldDescribe.isAccessible()) {
                continue;
            }

            if (shouldIncludeField(fieldName, fieldDescribe)) {
                fieldNames.add(fieldName);
            }
        }

        return fieldNames;
    }

    /**
     * @description Determines if a field should be included in the field list
     * @param fieldName The field name
     * @param fieldDescribe The field describe result
     * @return Boolean True if field should be included
     */
    private static Boolean shouldIncludeField(String fieldName, Schema.DescribeFieldResult fieldDescribe) {
        if (fieldDescribe.isCustom()) {
            return true; // Include all custom fields
        }

        // Always include critical fields for all objects
        if (fieldName == 'OwnerId' || fieldName == 'Name') {
            return true;
        }

        return SAFE_SYSTEM_FIELDS.contains(fieldName);
    }

    /**
     * @description Formats the field list with proper ordering
     * @param fieldNames Set of field names
     * @return String Comma-separated field list
     */
    private static String formatFieldList(Set<String> fieldNames) {
        // Always ensure Id is included
        fieldNames.add('Id');

        // Convert to list and sort
        List<String> sortedFields = new List<String>(fieldNames);
        sortedFields.sort();

        // Ensure Id is first
        if (sortedFields.contains('Id')) {
            sortedFields.remove(sortedFields.indexOf('Id'));
            sortedFields.add(0, 'Id');
        }

        return String.join(sortedFields, ', ');
    }
}
