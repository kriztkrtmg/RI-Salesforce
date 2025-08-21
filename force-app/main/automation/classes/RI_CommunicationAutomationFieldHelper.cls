/**
 * @description Helper class for Communication Automation field operations
 * @author Binod Mishra
 */
public with sharing class RI_CommunicationAutomationFieldHelper {
    /**
     * @description Returns a curated list of fields for Policy object for building conditions
     * @return List<Map<String, Object>> List of field options for Policy object
     */
    public static List<Map<String, Object>> getPolicyFieldOptions() {
        List<Map<String, Object>> results = new List<Map<String, Object>>();
        try {
            Schema.SObjectType sObjType = Schema.getGlobalDescribe().get('VRNA__Policy__c');
            if (sObjType == null) {
                return results;
            }
            Schema.DescribeSObjectResult d = sObjType.getDescribe();
            Map<String, Schema.SObjectField> fields = d.fields.getMap();

            // Only allow specific fields for condition builder
            List<String> fieldNames = new List<String>{
                'VRNA__Status__c',
                'VRNA__House__c',
                'CCV_Policy__c',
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
                'VRNA__Initial_Premium_Amount__c'
            };

            // Allowed types for condition builder
            Set<Schema.DisplayType> allowed = new Set<Schema.DisplayType>{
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

            // Create a list to sort by label
            List<Map<String, Object>> fieldList = new List<Map<String, Object>>();

            // Process fields and build field list
            fieldList = processFields(fieldNames, fields, allowed);

            // Sort by label
            fieldList.sort(new FieldLabelComparator());
            results.addAll(fieldList);

            return results;
        } catch (Exception e) {
            Logger.error('Error getting policy field options: ' + e.getMessage(), e);
            return results;
        }
    }

    /**
     * @description Comparator class for sorting fields by label
     * @author Binod Mishra
     */
    private class FieldLabelComparator implements Comparator<Map<String, Object>> {
        /**
         * @description Compares two field maps by their label values
         * @param a First field map
         * @param b Second field map
         * @return Integer Comparison result
         */
        public Integer compare(Map<String, Object> a, Map<String, Object> b) {
            String labelA = (String) a.get('label');
            String labelB = (String) b.get('label');
            return labelA.compareTo(labelB);
        }
    }

    /**
     * @description Processes fields and builds field information list
     * @param fieldNames List of field names to process
     * @param fields Map of field schema information
     * @param allowed Set of allowed field types
     * @return List<Map<String, Object>> List of processed field information
     */
    private static List<Map<String, Object>> processFields(
        List<String> fieldNames,
        Map<String, Schema.SObjectField> fields,
        Set<Schema.DisplayType> allowed
    ) {
        List<Map<String, Object>> fieldList = new List<Map<String, Object>>();

        // Loop through allowed fields instead of all schema fields
        for (String fieldName : fieldNames) {
            // Check if the field exists in the schema
            if (!fields.containsKey(fieldName)) {
                continue;
            }

            Schema.DescribeFieldResult fd = fields.get(fieldName).getDescribe();

            // Check if the field type is allowed
            if (!allowed.contains(fd.getType())) {
                continue;
            }

            Map<String, Object> fieldInfo = buildFieldInfo(fd);
            fieldList.add(fieldInfo);
        }

        return fieldList;
    }

    /**
     * @description Builds field information map from field describe result
     * @param fd The field describe result
     * @return Map<String, Object> The field information map
     */
    private static Map<String, Object> buildFieldInfo(Schema.DescribeFieldResult fd) {
        Map<String, Object> fieldInfo = new Map<String, Object>();
        fieldInfo.put('value', fd.getName());
        fieldInfo.put('label', fd.getLabel());
        fieldInfo.put('type', fd.getType().name());
        fieldInfo.put('required', fd.isNillable() == false);
        fieldInfo.put('defaultValue', fd.getDefaultValue());

        // Add picklist values if it's a picklist field
        if (fd.getType() == Schema.DisplayType.Picklist || fd.getType() == Schema.DisplayType.MultiPicklist) {
            List<Map<String, String>> options = buildPicklistOptions(fd.getPicklistValues());
            fieldInfo.put('picklistValues', options);
        }

        return fieldInfo;
    }

    /**
     * @description Builds picklist options from picklist entries
     * @param picklistValues List of picklist entries
     * @return List<Map<String, String>> List of picklist options
     */
    private static List<Map<String, String>> buildPicklistOptions(List<Schema.PicklistEntry> picklistValues) {
        List<Map<String, String>> options = new List<Map<String, String>>();
        for (Schema.PicklistEntry pe : picklistValues) {
            if (pe.isActive()) {
                Map<String, String> option = new Map<String, String>();
                option.put('value', pe.getValue());
                option.put('label', pe.getLabel());
                options.add(option);
            }
        }
        return options;
    }
}
