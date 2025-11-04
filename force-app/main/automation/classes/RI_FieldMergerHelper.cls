/**
 * @description Helper class for RI_FieldMerger to reduce complexity
 * Handles field merging, formatting, and relationship processing
 * @author Binod Mishra
 * @date 2025
 */
public with sharing class RI_FieldMergerHelper {
    /**
     * @description Merges all fields in the template by parsing {!ObjectName.FieldPath} patterns
     * Simple pattern-based approach: Find merge fields, get values, replace
     * @param htmlTemplate The HTML template
     * @param objectRecords Map of object names to their SObject records
     * @return String The merged HTML
     */
    public static String mergeAllFields(String htmlTemplate, Map<String, SObject> objectRecords) {
        // Handle null or empty inputs
        if (String.isBlank(htmlTemplate) || objectRecords == null || objectRecords.isEmpty()) {
            return htmlTemplate;
        }

        String mergedHtml = htmlTemplate;

        // Pattern to find all merge fields: {!ObjectName.FieldPath}
        Pattern pattern = Pattern.compile('\\{!([^.]+)\\.([^}]+)\\}');
        Matcher matcher = pattern.matcher(htmlTemplate);

        // Find all unique merge fields
        Set<String> mergeFields = new Set<String>();
        while (matcher.find()) {
            mergeFields.add(matcher.group(0)); // Full match: {!ObjectName.FieldPath}
        }

        // Replace each merge field with its value
        for (String mergeField : mergeFields) {
            matcher = pattern.matcher(mergeField);
            if (matcher.find()) {
                String objectName = matcher.group(1); // e.g., "VRNA__Policy__c", "Contact", "User"
                String fieldPath = matcher.group(2); // e.g., "Name" or "VRNA__Primary_Producer__r.Name"

                SObject record = objectRecords.get(objectName);
                if (record != null) {
                    Object fieldValue = getFieldValue(record, fieldPath);
                    String displayValue = RI_FieldMerger.formatFieldValue(fieldValue);
                    mergedHtml = mergedHtml.replace(mergeField, displayValue);
                }
            }
        }

        return mergedHtml;
    }

    /**
     * @description Gets field value from record, navigating through relationship fields if needed
     * @param record The SObject record
     * @param fieldPath The field path (e.g., "Name" or "VRNA__Primary_Producer__r.Name")
     * @return Object The field value
     */
    private static Object getFieldValue(SObject record, String fieldPath) {
        if (record == null || String.isBlank(fieldPath)) {
            return null;
        }

        try {
            // Check if this is a relationship field (contains a dot)
            if (fieldPath.contains('.')) {
                // Split into parts: e.g., "VRNA__Primary_Producer__r.Name" -> ["VRNA__Primary_Producer__r", "Name"]
                List<String> parts = fieldPath.split('\\.');

                // Navigate through relationships
                SObject currentRecord = record;
                for (Integer i = 0; i < parts.size() - 1; i++) {
                    currentRecord = currentRecord.getSObject(parts[i]);
                    if (currentRecord == null) {
                        return null;
                    }
                }

                // Get the final field value
                return currentRecord.get(parts[parts.size() - 1]);
            } else {
                // Simple field, get directly
                return record.get(fieldPath);
            }
        } catch (Exception e) {
            Logger.warn('Error getting field value for path: ' + fieldPath + ' - ' + e.getMessage());
            return null;
        }
    }

    /**
     * @description Merges System merge fields
     * @param htmlTemplate The HTML template
     * @return String The merged HTML
     */
    public static String mergeSystemFields(String htmlTemplate) {
        String mergedHtml = htmlTemplate;

        try {
            // Replace System merge fields with actual values
            mergedHtml = mergedHtml.replace('{!System.TODAY}', Date.today().format());
            mergedHtml = mergedHtml.replace('{!System.NOW}', DateTime.now().format());
            mergedHtml = mergedHtml.replace('{!System.USER_NAME}', UserInfo.getName());
            mergedHtml = mergedHtml.replace('{!System.ORGANIZATION_NAME}', UserInfo.getOrganizationName());
            mergedHtml = mergedHtml.replace('{!System.ORGANIZATION_ID}', UserInfo.getOrganizationId());

            // Query Organization for Address and Phone (only if the fields are in the template)
            if (
                (mergedHtml.contains('{!System.ORGANIZATION_ADDRESS}') ||
                mergedHtml.contains('{!System.ORGANIZATION_PHONE}')) && Schema.sObjectType.Organization.isAccessible()
            ) {
                List<Organization> orgs = [SELECT Address, Phone FROM Organization LIMIT 1];
                if (!orgs.isEmpty()) {
                    Organization org = orgs[0];

                    String orgAddress = org.Address != null ? String.valueOf(org.Address) : '';
                    mergedHtml = mergedHtml.replace('{!System.ORGANIZATION_ADDRESS}', orgAddress);

                    String orgPhone = org.Phone != null ? org.Phone : '';
                    mergedHtml = mergedHtml.replace('{!System.ORGANIZATION_PHONE}', orgPhone);
                }
            }
        } catch (Exception e) {
            Logger.warn('Error merging system fields: ' + e.getMessage());
        }

        return mergedHtml;
    }

    /**
     * @description Gets SObject type from object name
     * @param objectName The name of the object
     * @return Schema.SObjectType The SObject type
     */
    public static Schema.SObjectType getSObjectType(String objectName) {
        switch on objectName {
            when 'Contact' {
                return Contact.SObjectType;
            }
            when 'User' {
                return User.SObjectType;
            }
            when 'VRNA__Policy__c' {
                return VRNA__Policy__c.SObjectType;
            }
            when 'Account' {
                return Account.SObjectType;
            }
            when 'System' {
                // System fields are handled separately
                return null;
            }
            when else {
                return null;
            }
        }
    }

    /**
     * @description Gets System merge fields (non-SObject fields)
     * @return List<Map<String, Object>> List of System merge fields
     */
    public static List<Map<String, Object>> getSystemMergeFields() {
        List<Map<String, Object>> systemFields = new List<Map<String, Object>>();

        // Define system fields
        Map<String, String> systemFieldLabels = new Map<String, String>{
            'TODAY' => 'Today\'s Date',
            'NOW' => 'Current Date/Time',
            'USER_NAME' => 'Current User Name',
            'ORGANIZATION_NAME' => 'Organization Name',
            'ORGANIZATION_ADDRESS' => 'Organization Address',
            'ORGANIZATION_PHONE' => 'Organization Phone'
        };

        for (String fieldName : systemFieldLabels.keySet()) {
            Map<String, Object> fieldInfo = new Map<String, Object>();
            fieldInfo.put('value', '{!System.' + fieldName + '}');
            fieldInfo.put('label', systemFieldLabels.get(fieldName));
            fieldInfo.put('type', 'System');
            fieldInfo.put('icon', getFieldIcon('System'));
            systemFields.add(fieldInfo);
        }

        return systemFields;
    }

    /**
     * @description Gets Policy relationship fields using comprehensive field list from RI_CommAutomationFieldDefinitions
     * @return List<Map<String, Object>> List of relationship merge fields
     */
    public static List<Map<String, Object>> getPolicyRelationshipFields() {
        List<Map<String, Object>> relationshipFields = new List<Map<String, Object>>();

        // Get comprehensive relationship fields from RI_CommAutomationFieldDefinitions
        Map<String, String> policyFieldMap = RI_CommAutomationFieldDefinitions.getFieldsForObject('VRNA__Policy__c');
        Set<String> policyRelationshipFields = policyFieldMap.keySet();

        for (String fieldName : policyRelationshipFields) {
            String label = policyFieldMap.get(fieldName); // Use the label from the field map
            relationshipFields.add(createRelationshipField(fieldName, label));
        }

        return relationshipFields;
    }

    /**
     * @description Creates a relationship field entry
     * @param fieldName The field name
     * @param fieldLabel The field label
     * @return Map<String, Object> The field information map
     */
    public static Map<String, Object> createRelationshipField(String fieldName, String fieldLabel) {
        Map<String, Object> fieldInfo = new Map<String, Object>();
        fieldInfo.put('value', '{!VRNA__Policy__c.' + fieldName + '}');
        fieldInfo.put('label', fieldLabel);
        fieldInfo.put('type', 'VRNA__Policy__c');
        return fieldInfo;
    }

    /**
     * @description Gets the appropriate icon for an object
     * @param objectName The name of the object
     * @return String The icon name
     */
    public static String getFieldIcon(String objectName) {
        Map<String, String> objectIcons = new Map<String, String>{
            'Contact' => 'utility:user',
            'User' => 'utility:user',
            'VRNA__Policy__c' => 'utility:file',
            'Account' => 'utility:account',
            'System' => 'utility:settings'
        };

        return objectIcons.containsKey(objectName) ? objectIcons.get(objectName) : 'utility:custom';
    }
}
