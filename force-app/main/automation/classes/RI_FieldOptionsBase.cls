/**
 * @description Base class for field options containing common logic
 * @author Binod Mishra
 * @date 2025
 */
public abstract with sharing class RI_FieldOptionsBase {
    /**
     * @description Common method to get field options for any object
     * @param objectApiName The API name of the object
     * @param fieldNames List of field names to include
     * @param className Name of the calling class for logging
     * @return List<Map<String, Object>> List of field options
     */
    public static List<Map<String, Object>> getFieldOptions(
        String objectApiName,
        List<String> fieldNames,
        String className
    ) {
        List<Map<String, Object>> results = new List<Map<String, Object>>();
        try {
            Logger.info(className + '.getFieldOptions() called');
            Schema.SObjectType sObjType = Schema.getGlobalDescribe().get(objectApiName);
            if (sObjType == null) {
                Logger.error(objectApiName + ' object not found in schema');
                return results;
            }
            Schema.DescribeSObjectResult d = sObjType.getDescribe();
            Map<String, Schema.SObjectField> fields = d.fields.getMap();

            // Allowed types for condition builder
            Set<Schema.DisplayType> allowed = getAllowedFieldTypes();

            // Process specific fields from the include list
            List<Map<String, Object>> fieldList = RI_CommunicationAutomationFieldHelper.processSpecificFieldsPublic(
                fieldNames,
                fields,
                allowed,
                objectApiName
            );

            // Sort by label
            fieldList.sort(new RI_CommunicationAutomationFieldHelper.FieldLabelComparatorPublic());
            results.addAll(fieldList);

            Logger.info(className + ' returning ' + results.size() + ' fields');
            return results;
        } catch (Exception e) {
            Logger.error('Error in ' + className + ': ' + e.getMessage(), e);
            return results;
        }
    }

    /**
     * @description Returns the set of allowed field types for condition builder
     * @return Set<Schema.DisplayType> Set of allowed field types
     */
    private static Set<Schema.DisplayType> getAllowedFieldTypes() {
        return new Set<Schema.DisplayType>{
            Schema.DisplayType.String,
            Schema.DisplayType.TextArea,
            Schema.DisplayType.Email,
            Schema.DisplayType.Phone,
            Schema.DisplayType.Picklist,
            Schema.DisplayType.MultiPicklist,
            Schema.DisplayType.Id,
            Schema.DisplayType.Reference,
            Schema.DisplayType.Currency,
            Schema.DisplayType.Double,
            Schema.DisplayType.Integer,
            Schema.DisplayType.Percent,
            Schema.DisplayType.Date,
            Schema.DisplayType.Datetime,
            Schema.DisplayType.Boolean
        };
    }

    // Note: Subclasses should implement getFieldNames() method
    // This is not abstract because static methods cannot be abstract in Apex
}
