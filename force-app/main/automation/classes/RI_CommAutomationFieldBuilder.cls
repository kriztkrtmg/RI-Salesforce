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
