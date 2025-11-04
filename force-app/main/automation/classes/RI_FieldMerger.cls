/**
 * @description Custom field merger class for HTML email templates
 *              Replaces merge field placeholders with actual data from object maps
 * @author Renegade
 * @date 2025
 */
public class RI_FieldMerger {
    /**
     * @description Merges HTML template with actual SObject records
     * @param htmlTemplate The HTML template containing merge field placeholders
     * @param objectRecords Map of object names to their SObject records (e.g., 'Contact' => Contact record, 'VRNA__Policy__c' => Policy record)
     * @return String The merged HTML with actual data
     */
    public static String mergeTemplate(String htmlTemplate, Map<String, SObject> objectRecords) {
        if (String.isBlank(htmlTemplate) || objectRecords == null || objectRecords.isEmpty()) {
            Logger.warn('No HTML template or object records found for merge');
            return htmlTemplate;
        }

        String mergedHtml = htmlTemplate;

        // Process System fields first (they don't depend on records)
        mergedHtml = RI_FieldMergerHelper.mergeSystemFields(mergedHtml);

        // Simple pattern-based merge: Find all {!ObjectName.FieldPath} and replace with values
        if (objectRecords != null && !objectRecords.isEmpty()) {
            mergedHtml = RI_FieldMergerHelper.mergeAllFields(mergedHtml, objectRecords);
        }

        return mergedHtml;
    }

    /**
     * @description Merges HTML template with individual SObject records (convenience method)
     * @param htmlTemplate The HTML template containing merge field placeholders
     * @param contactRecord Contact record (optional)
     * @param userRecord User record (optional)
     * @param policyRecord VRNA__Policy__c record (optional)
     * @param accountRecord Account record (optional)
     * @return String The merged HTML with actual data
     */
    @SuppressWarnings('PMD.ExcessiveParameterList')
    public static String mergeTemplate(
        String htmlTemplate,
        Contact contactRecord,
        User userRecord,
        VRNA__Policy__c policyRecord,
        Account accountRecord
    ) {
        Map<String, SObject> objectRecords = new Map<String, SObject>();

        if (contactRecord != null) {
            objectRecords.put('Contact', contactRecord);
        }
        if (userRecord != null) {
            objectRecords.put('User', userRecord);
        }
        if (policyRecord != null) {
            objectRecords.put('VRNA__Policy__c', policyRecord);
        }
        if (accountRecord != null) {
            objectRecords.put('Account', accountRecord);
        }

        return mergeTemplate(htmlTemplate, objectRecords);
    }

    /**
     * @description Formats field values for display
     * @param fieldValue The field value to format
     * @return String The formatted display value
     */
    public static String formatFieldValue(Object fieldValue) {
        if (fieldValue == null) {
            return '';
        }

        if (fieldValue instanceof Date) {
            return ((Date) fieldValue).format();
        } else if (fieldValue instanceof DateTime) {
            return ((DateTime) fieldValue).format();
        } else if (fieldValue instanceof Decimal) {
            Decimal decimalValue = (Decimal) fieldValue;
            return decimalValue.setScale(2).toPlainString();
        } else if (fieldValue instanceof Double) {
            return String.valueOf(fieldValue);
        } else if (fieldValue instanceof SObject) {
            return '';
        } else {
            return String.valueOf(fieldValue);
        }
    }

    /**
     * @description Gets filtered available merge fields for an object based on our comprehensive field lists
     * @param objectName The name of the object
     * @return List<Map<String, Object>> List of available merge fields
     */
    public static List<Map<String, Object>> getAvailableMergeFields(String objectName) {
        List<Map<String, Object>> mergeFields = new List<Map<String, Object>>();

        try {
            // Handle System fields separately
            if (objectName == 'System') {
                return RI_FieldMergerHelper.getSystemMergeFields();
            }

            // Get SObject type and describe fields
            Schema.SObjectType objectType = RI_FieldMergerHelper.getSObjectType(objectName);
            if (objectType == null) {
                return mergeFields;
            }

            // Get the field map from RI_CommAutomationFieldDefinitions
            Map<String, String> fieldDefinitions = RI_CommAutomationFieldDefinitions.getFieldsForObject(objectName);

            for (String fieldName : fieldDefinitions.keySet()) {
                Map<String, Object> fieldInfo = new Map<String, Object>();
                fieldInfo.put('value', '{!' + objectName + '.' + fieldName + '}');
                fieldInfo.put('label', fieldDefinitions.get(fieldName)); // Use our centralized field labels
                fieldInfo.put('type', objectName);
                fieldInfo.put('icon', RI_FieldMergerHelper.getFieldIcon(objectName));
                mergeFields.add(fieldInfo);
            }

            // Add relationship fields for Policy object
            if (objectName == 'VRNA__Policy__c') {
                mergeFields.addAll(RI_FieldMergerHelper.getPolicyRelationshipFields());
            }
        } catch (Exception e) {
            // If schema access fails, return empty list
            Logger.warn('Error getting merge fields for ' + objectName + ': ' + e.getMessage());
        }

        Logger.info('Final merge fields count for ' + objectName + ': ' + mergeFields.size());
        return mergeFields;
    }
}
