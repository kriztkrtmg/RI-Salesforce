/**
 * @description Helper class for Communication Automation field operations
 * @author Binod Mishra
 * @date 2025
 */
public with sharing class RI_CommunicationAutomationFieldHelper {
    /**
     * @description Returns field options for the specified object
     * @param objectName The API name of the object
     * @return List<Map<String, Object>> List of field options
     */
    public static List<Map<String, Object>> getFieldOptions(String objectName) {
        Logger.info('RI_CommunicationAutomationFieldHelper.getFieldOptions called with objectName: ' + objectName);
        if (objectName == 'Account') {
            Logger.info('Calling getAccountFieldOptions()');
            return getAccountFieldOptions();
        } else {
            Logger.info('Calling getPolicyFieldOptions()');
            return getPolicyFieldOptions();
        }
    }

    /**
     * @description Returns a curated list of fields for Account object for building conditions
     * @return List<Map<String, Object>> List of field options for Account object
     */
    public static List<Map<String, Object>> getAccountFieldOptions() {
        return RI_AccountFieldOptions.getFieldOptions();
    }

    /**
     * @description Returns a curated list of fields for Policy object for building conditions
     * @return List<Map<String, Object>> List of field options for Policy object
     */
    public static List<Map<String, Object>> getPolicyFieldOptions() {
        return RI_PolicyFieldOptions.getFieldOptions();
    }

    /**
     * @description Comparator class for sorting fields by label
     * @author Binod Mishra
     */
    public class FieldLabelComparatorPublic implements Comparator<Map<String, Object>> {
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
     * @description Comparator class for sorting fields by label (deprecated - use FieldLabelComparatorPublic)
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
     * @description Processes specific fields and builds field information list (public for use by field option classes)
     * @param fieldNames List of field names to include
     * @param fields Map of all field schema information
     * @param allowed Set of allowed field types
     * @param objectName The API name of the object
     * @return List<Map<String, Object>> List of processed field information
     */
    @SuppressWarnings('PMD.ExcessiveParameterList')
    public static List<Map<String, Object>> processSpecificFieldsPublic(
        List<String> fieldNames,
        Map<String, Schema.SObjectField> fields,
        Set<Schema.DisplayType> allowed,
        String objectName
    ) {
        List<Map<String, Object>> fieldList = new List<Map<String, Object>>();

        // Loop through specific fields from the include list
        for (String fieldName : fieldNames) {
            // Check if the field exists in the schema
            if (!fields.containsKey(fieldName)) {
                continue;
            }

            Schema.DescribeFieldResult fd = fields.get(fieldName).getDescribe();

            // Check if the field is accessible to the current user
            if (!fd.isAccessible()) {
                continue;
            }

            // Check if the field type is allowed
            if (!allowed.contains(fd.getType())) {
                continue;
            }

            Map<String, Object> fieldInfo = buildFieldInfo(fd, objectName);
            fieldList.add(fieldInfo);
        }

        return fieldList;
    }

    /**
     * @description Builds field information map from field describe result
     * @param fd The field describe result
     * @param objectName The API name of the object
     * @return Map<String, Object> The field information map
     */
    private static Map<String, Object> buildFieldInfo(Schema.DescribeFieldResult fd, String objectName) {
        Map<String, Object> fieldInfo = new Map<String, Object>();
        fieldInfo.put('value', fd.getName());

        // Get custom label override or use default label
        String fieldLabel = getCustomFieldLabel(fd.getName(), fd.getLabel());
        fieldInfo.put('label', fieldLabel);

        fieldInfo.put('type', fd.getType().name());
        fieldInfo.put('required', fd.isNillable() == false);
        fieldInfo.put('defaultValue', fd.getDefaultValue());

        // Add field type-specific properties
        buildRecordTypeInfo(fieldInfo, fd, objectName);

        return fieldInfo;
    }

    /**
     * @description Gets custom label override for specific fields
     * @param fieldName The API name of the field
     * @param defaultLabel The default label from schema
     * @return String The custom label or default label
     */
    private static String getCustomFieldLabel(String fieldName, String defaultLabel) {
        // Custom label overrides for better readability
        Map<String, String> customLabels = new Map<String, String>{
            'OwnerId' => 'Owner',
            'RecordTypeId' => 'Record Type'
        };

        return customLabels.containsKey(fieldName) ? customLabels.get(fieldName) : defaultLabel;
    }

    private static Map<String, Object> buildRecordTypeInfo(
        Map<String, Object> fieldInfo,
        Schema.DescribeFieldResult fd,
        String objectName
    ) {
        switch on fd.getType() {
            when PICKLIST, MULTIPICKLIST {
                fieldInfo.put('dataType', 'Picklist');
                fieldInfo.put('inputType', 'multiselect');
                fieldInfo.put('isPicklist', true);
                fieldInfo.put('isMultiSelect', fd.getType() == Schema.DisplayType.MultiPicklist);
                List<Map<String, String>> options = buildPicklistOptions(fd.getPicklistValues());
                fieldInfo.put('picklistValues', options);
            }
            when BOOLEAN {
                fieldInfo.put('dataType', 'Boolean');
                fieldInfo.put('inputType', 'checkbox');
                fieldInfo.put('isBoolean', true);
            }
            when DATE {
                fieldInfo.put('dataType', 'Date');
                fieldInfo.put('inputType', 'date');
                fieldInfo.put('isDate', true);
            }
            when DATETIME {
                fieldInfo.put('dataType', 'DateTime');
                fieldInfo.put('inputType', 'date');
                fieldInfo.put('isDate', true);
            }
            when CURRENCY, DOUBLE, INTEGER, PERCENT {
                fieldInfo.put('dataType', fd.getType().name());
                fieldInfo.put('inputType', 'number');
                fieldInfo.put('isCurrency', fd.getType() == Schema.DisplayType.Currency);
                fieldInfo.put('isPercent', fd.getType() == Schema.DisplayType.Percent);
            }
            when REFERENCE {
                buildLookupTypeInfo(fieldInfo, fd, objectName);
            }
            when STRING, TEXTAREA, EMAIL, PHONE {
                fieldInfo.put('dataType', fd.getType().name());
                fieldInfo.put('inputType', fd.getType() == Schema.DisplayType.TextArea ? 'textarea' : 'text');
            }
            when else {
                fieldInfo.put('dataType', fd.getType().name());
                fieldInfo.put('inputType', 'text');
            }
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

    private static Map<String, Object> buildLookupTypeInfo(
        Map<String, Object> fieldInfo,
        Schema.DescribeFieldResult fd,
        String objectName
    ) {
        fieldInfo.put('dataType', 'Lookup');
        fieldInfo.put('inputType', 'multiselect');
        fieldInfo.put('isLookup', true);
        List<Schema.SObjectType> referenceTo = fd.getReferenceTo();
        if (!referenceTo.isEmpty()) {
            String lookupObject = referenceTo[0].getDescribe().getName();
            fieldInfo.put('lookupObject', lookupObject);

            if (lookupObject == 'User') {
                fieldInfo.put('isUserField', true);
            }
        }

        if (fd.getName() == 'RecordTypeId') {
            fieldInfo.put('dataType', 'Record Type');
            fieldInfo.put('isRecordType', true);

            List<Map<String, String>> recordTypeOptions = getRecordTypeOptions(objectName);
            fieldInfo.put('picklistValues', recordTypeOptions);
        }
        return fieldInfo;
    }
    /**
     * @description Gets record type options for a given object
     * @param objectName The API name of the object
     * @return List<Map<String, String>> List of record type options
     */
    private static List<Map<String, String>> getRecordTypeOptions(String objectName) {
        List<Map<String, String>> options = new List<Map<String, String>>();

        try {
            Schema.SObjectType sObjType = Schema.getGlobalDescribe().get(objectName);
            if (sObjType != null) {
                Schema.DescribeSObjectResult describe = sObjType.getDescribe();
                Map<Id, Schema.RecordTypeInfo> recordTypeInfos = describe.getRecordTypeInfosById();

                for (Schema.RecordTypeInfo rti : recordTypeInfos.values()) {
                    if (rti.isActive() && rti.isAvailable()) {
                        Map<String, String> option = new Map<String, String>();
                        option.put('value', rti.getRecordTypeId());
                        option.put('label', rti.getName());
                        options.add(option);
                    }
                }
            }
        } catch (Exception e) {
            Logger.error('Error getting record type options for ' + objectName + ': ' + e.getMessage(), e);
        }

        return options;
    }
}
