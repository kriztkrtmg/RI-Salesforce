/**
 * @description Helper class for building dynamic field lists
 *              Handles field collection and formatting for automation queries
 * @author Renegade
 */
public with sharing class RI_CommAutomationFieldBuilder {
    /**
     * @description Gets the set of Policy relationship fields for use in merge templates
     * @return Set<String> Set of relationship field names
     */
    public static Set<String> getPolicyRelationshipFields() {
        return RI_CommAutomationFieldDefinitions.getPolicyRelationshipFields();
    }

    /**
     * @description Gets the set of safe system fields for filtering
     * @return Set<String> Set of safe system field names
     */
    public static Set<String> getSafeSystemFields() {
        return RI_CommAutomationFieldDefinitions.getSafeSystemFields();
    }

    /**
     * @description Gets user-friendly label for a field name
     * @param objectName The name of the object
     * @param fieldName The API field name
     * @return String User-friendly label
     */
    public static String getFieldLabel(String objectName, String fieldName) {
        return RI_CommAutomationFieldDefinitions.getFieldLabel(objectName, fieldName);
    }

    /**
     * @description Gets user-friendly label for a field name (defaults to Policy object)
     * @param fieldName The API field name
     * @return String User-friendly label
     */
    public static String getFieldLabel(String fieldName) {
        return RI_CommAutomationFieldDefinitions.getFieldLabel(fieldName);
    }

    /**
     * @description Gets appropriate icon for a relationship field based on its type
     * @param fieldName The API field name
     * @return String Icon name
     */
    public static String getRelationshipFieldIcon(String fieldName) {
        if (fieldName.contains('__r.')) {
            if (fieldName.contains('VRNA__Account__r') || fieldName.contains('Primary_Contact__r')) {
                return 'standard:account';
            } else if (
                fieldName.contains('__r.') &&
                (fieldName.contains('Producer') ||
                fieldName.contains('Manager') ||
                fieldName.contains('Representative') ||
                fieldName.contains('Specialist') ||
                fieldName.contains('Requestor') ||
                fieldName.contains('Claimed_By'))
            ) {
                return 'utility:user';
            } else if (fieldName.contains('Billing_Company') || fieldName.contains('Issuing_Carrier')) {
                return 'standard:account';
            } else {
                return 'utility:link';
            }
        }
        return 'utility:link';
    }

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

            // Get fields from field definitions for the object only
            Map<String, String> fieldMap = RI_CommAutomationFieldDefinitions.getFieldsForObject(objectName);
            Set<String> definedFields = fieldMap.keySet();

            return formatFieldList(definedFields);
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

        // Check if field is in any of the defined field sets
        return RI_CommAutomationFieldDefinitions.POLICY_FIELDS.containsKey(fieldName) ||
            RI_CommAutomationFieldDefinitions.CONTACT_FIELDS.containsKey(fieldName) ||
            RI_CommAutomationFieldDefinitions.USER_FIELDS.containsKey(fieldName) ||
            RI_CommAutomationFieldDefinitions.ACCOUNT_FIELDS.containsKey(fieldName);
    }

    /**
     * @description Formats the field list with proper ordering
     * @param fieldNames Set of field names
     * @return String Comma-separated field list
     */
    private static String formatFieldList(Set<String> fieldNames) {
        // Create a mutable copy of the field names
        Set<String> mutableFieldNames = new Set<String>(fieldNames);

        // Always ensure Id is included
        mutableFieldNames.add('Id');

        // Convert to list and sort
        List<String> sortedFields = new List<String>(mutableFieldNames);
        sortedFields.sort();

        // Ensure Id is first
        if (sortedFields.contains('Id')) {
            sortedFields.remove(sortedFields.indexOf('Id'));
            sortedFields.add(0, 'Id');
        }

        return String.join(sortedFields, ', ');
    }
}
