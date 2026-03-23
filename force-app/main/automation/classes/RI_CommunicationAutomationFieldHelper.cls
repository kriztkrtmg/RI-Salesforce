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
        } else if (objectName == 'VRNA__Change_Request_Endorsement__c') {
            Logger.info('Calling getChangeRequestEndorsementFieldOptions()');
            return RI_ChangeRequestEndorsementFieldOptions.getFieldOptions();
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
            // Check if this is a relationship field (contains dot notation)
            if (fieldName.contains('.')) {
                Map<String, Object> relationshipFieldInfo = processRelationshipField(fieldName, objectName, allowed);
                if (relationshipFieldInfo != null) {
                    fieldList.add(relationshipFieldInfo);
                }
                continue;
            }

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
     * @description Processes a relationship field (e.g., VRNA__Superseded_By__r.VRNA__Status__c)
     * @param fieldPath The full field path with relationship notation
     * @param baseObjectName The base object API name
     * @param allowed Set of allowed field types
     * @return Map<String, Object> Field info map or null if not accessible
     */
    private static Map<String, Object> processRelationshipField(
        String fieldPath,
        String baseObjectName,
        Set<Schema.DisplayType> allowed
    ) {
        try {
            // Split the field path (e.g., "VRNA__Superseded_By__r.VRNA__Status__c")
            List<String> pathParts = fieldPath.split('\\.');
            if (pathParts.size() < 2) {
                return null;
            }

            // Get the base object schema
            Schema.SObjectType currentObjectType = Schema.getGlobalDescribe().get(baseObjectName);
            if (currentObjectType == null) {
                return null;
            }

            Schema.DescribeFieldResult targetFieldDescribe = null;
            String relationshipLabel = '';

            // Traverse through the relationship path
            for (Integer i = 0; i < pathParts.size(); i++) {
                String part = pathParts[i];
                Map<String, Schema.SObjectField> currentFields = currentObjectType.getDescribe().fields.getMap();

                if (i < pathParts.size() - 1) {
                    // This is a relationship part (e.g., VRNA__Superseded_By__r)
                    // Convert relationship name to field name (remove __r, add __c for custom, or handle standard)
                    String lookupFieldName = part.endsWith('__r')
                        ? part.substring(0, part.length() - 1) +
                          'c' // __r -> __c
                        : part + 'Id'; // Standard relationship (e.g., Account -> AccountId)

                    Schema.SObjectField lookupField = currentFields.get(lookupFieldName);
                    if (lookupField == null) {
                        // Try without the Id suffix for standard relationships
                        lookupField = currentFields.get(part);
                        if (lookupField == null) {
                            return null;
                        }
                    }

                    Schema.DescribeFieldResult lookupDescribe = lookupField.getDescribe();
                    if (!lookupDescribe.isAccessible()) {
                        return null;
                    }

                    // Build relationship label
                    if (String.isBlank(relationshipLabel)) {
                        relationshipLabel = lookupDescribe.getLabel();
                    } else {
                        relationshipLabel += ' ' + lookupDescribe.getLabel();
                    }

                    // Get the related object type
                    List<Schema.SObjectType> referenceTo = lookupDescribe.getReferenceTo();
                    if (referenceTo.isEmpty()) {
                        return null;
                    }
                    currentObjectType = referenceTo[0];
                } else {
                    // This is the target field (e.g., VRNA__Status__c)
                    Schema.SObjectField targetField = currentFields.get(part);
                    if (targetField == null) {
                        return null;
                    }
                    targetFieldDescribe = targetField.getDescribe();
                }
            }

            if (targetFieldDescribe == null || !targetFieldDescribe.isAccessible()) {
                return null;
            }

            // Check if the field type is allowed
            if (!allowed.contains(targetFieldDescribe.getType())) {
                return null;
            }

            // Build the field info with the full path as value
            Map<String, Object> fieldInfo = buildFieldInfo(targetFieldDescribe, baseObjectName);
            fieldInfo.put('value', fieldPath); // Use full path as the value
            fieldInfo.put('label', relationshipLabel + ' ' + targetFieldDescribe.getLabel()); // Combined label
            fieldInfo.put('isRelationshipField', true);

            return fieldInfo;
        } catch (Exception e) {
            Logger.error('Error processing relationship field ' + fieldPath + ': ' + e.getMessage(), e);
            return null;
        }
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
