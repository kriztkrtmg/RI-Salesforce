/**
 * @description Custom field merger class for HTML email templates
 *              Replaces merge field placeholders with actual data from object maps
 * @author Renegade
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

        // Process each object record
        for (String objectName : objectRecords.keySet()) {
            SObject record = objectRecords.get(objectName);
            if (record != null) {
                mergedHtml = RI_FieldMergerHelper.mergeSObjectFields(mergedHtml, objectName, record);
            }
        }

        return mergedHtml;
    }

    /**
     * @description Merges HTML template with data from object maps (legacy method for backward compatibility)
     * @param htmlTemplate The HTML template containing merge field placeholders
     * @param objectDataMap Map of object names to their data (e.g., 'Contact' => Contact record, 'VRNA__Policy__c' => Policy record)
     * @return String The merged HTML with actual data
     */
    public static String mergeTemplateWithMap(String htmlTemplate, Map<String, Object> objectDataMap) {
        if (String.isBlank(htmlTemplate) || objectDataMap == null || objectDataMap.isEmpty()) {
            Logger.warn('No HTML template or object data map found for merge');
            return htmlTemplate;
        }

        String mergedHtml = htmlTemplate;

        // Process each object in the data map
        for (String objectName : objectDataMap.keySet()) {
            Object objData = objectDataMap.get(objectName);

            if (objData instanceof SObject) {
                mergedHtml = RI_FieldMergerHelper.mergeSObjectFields(mergedHtml, objectName, (SObject) objData);
            } else if (objData instanceof Map<String, Object>) {
                mergedHtml = RI_FieldMergerHelper.mergeMapFields(mergedHtml, objectName, (Map<String, Object>) objData);
            }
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

            Map<String, Schema.SObjectField> fieldMap = objectType.getDescribe().fields.getMap();

            // Get the filtered field list from RI_CommAutomationFieldBuilder
            Set<String> allowedFields = getFilteredFieldList(objectName);

            for (String fieldName : allowedFields) {
                Schema.SObjectField field = fieldMap.get(fieldName);
                if (field == null) {
                    continue; // Skip if field doesn't exist in the object
                }
                Schema.DescribeFieldResult fieldDescribe = field.getDescribe();

                // Skip non-accessible fields
                if (!fieldDescribe.isAccessible()) {
                    continue;
                }

                Map<String, Object> fieldInfo = new Map<String, Object>();
                fieldInfo.put('value', '{!' + objectName + '.' + fieldName + '}');
                fieldInfo.put('label', fieldDescribe.getLabel());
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

        System.debug(LoggingLevel.INFO, 'Final merge fields count for ' + objectName + ': ' + mergeFields.size());
        return mergeFields;
    }

    /**
     * @description Gets the filtered field list for an object based on our comprehensive field lists
     * @param objectName The name of the object
     * @return Set<String> Set of allowed field names
     */
    private static Set<String> getFilteredFieldList(String objectName) {
        Set<String> allowedFields = new Set<String>();

        if (objectName == 'VRNA__Policy__c') {
            // For Policy objects, use our comprehensive field list
            allowedFields.addAll(RI_CommAutomationFieldBuilder.getSafeSystemFields());
        } else if (objectName == 'Contact') {
            // Based on analysis of email templates, only these Contact fields are actually used
            allowedFields.addAll(
                new Set<String>{
                    'Id',
                    'Name',
                    'FirstName',
                    'LastName',
                    'Email',
                    'Phone',
                    'MailingStreet',
                    'MailingCity',
                    'MailingState',
                    'MailingPostalCode',
                    'MailingCountry',
                    'AccountId',
                    'Title',
                    'Department',
                    'MobilePhone',
                    'HomePhone',
                    'OtherPhone',
                    'Fax'
                }
            );
        } else if (objectName == 'User') {
            // For User objects, include comprehensive fields
            allowedFields.addAll(
                new Set<String>{
                    'Id',
                    'Name',
                    'FirstName',
                    'LastName',
                    'Email',
                    'Phone',
                    'Title',
                    'Department',
                    'Username',
                    'IsActive',
                    'MobilePhone',
                    'Alias',
                    'TimeZoneSidKey',
                    'LocaleSidKey',
                    'EmailEncodingKey',
                    'LanguageLocaleKey',
                    'ManagerId',
                    'CreatedDate',
                    'LastModifiedDate'
                }
            );
        } else if (objectName == 'Account') {
            // For Account objects, include standard fields
            allowedFields.addAll(
                new Set<String>{
                    'Id',
                    'Name',
                    'Phone',
                    'Website',
                    'Industry',
                    'Type',
                    'BillingStreet',
                    'BillingCity',
                    'BillingState',
                    'BillingPostalCode',
                    'BillingCountry',
                    'ShippingStreet',
                    'ShippingCity',
                    'ShippingState',
                    'ShippingPostalCode',
                    'ShippingCountry',
                    'VRNA__Email__c'
                }
            );
        } else {
            // For other objects, include basic fields
            allowedFields.addAll(new Set<String>{ 'Id', 'Name', 'CreatedDate', 'LastModifiedDate' });
        }

        return allowedFields;
    }
}
