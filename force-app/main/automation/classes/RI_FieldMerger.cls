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
            return htmlTemplate;
        }

        String mergedHtml = htmlTemplate;

        // Process each object record
        for (String objectName : objectRecords.keySet()) {
            SObject record = objectRecords.get(objectName);
            if (record != null) {
                mergedHtml = mergeSObjectFields(mergedHtml, objectName, record);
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
            return htmlTemplate;
        }

        String mergedHtml = htmlTemplate;

        // Process each object in the data map
        for (String objectName : objectDataMap.keySet()) {
            Object objData = objectDataMap.get(objectName);

            if (objData instanceof SObject) {
                mergedHtml = mergeSObjectFields(mergedHtml, objectName, (SObject) objData);
            } else if (objData instanceof Map<String, Object>) {
                mergedHtml = mergeMapFields(mergedHtml, objectName, (Map<String, Object>) objData);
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
     * @description Merges fields from an SObject
     * @param htmlTemplate The HTML template
     * @param objectName The name of the object (e.g., 'Contact', 'VRNA__Policy__c')
     * @param record The SObject record
     * @return String The merged HTML
     */
    private static String mergeSObjectFields(String htmlTemplate, String objectName, SObject record) {
        String mergedHtml = htmlTemplate;

        // Check for null parameters
        if (String.isBlank(objectName) || record == null) {
            Logger.warn(
                'mergeSObjectFields called with null objectName or record - objectName: ' +
                    objectName +
                    ', record: ' +
                    record
            );
            return mergedHtml;
        }

        // Get all field values from the record
        Map<String, Object> fieldMap = record.getPopulatedFieldsAsMap();

        for (String fieldName : fieldMap.keySet()) {
            Object fieldValue = fieldMap.get(fieldName);
            String mergeField = '{!' + objectName + '.' + fieldName + '}';
            String displayValue = formatFieldValue(fieldValue);
            mergedHtml = mergedHtml.replace(mergeField, displayValue);
        }

        // Handle relationship fields for Policy object
        if (objectName == 'VRNA__Policy__c') {
            mergedHtml = mergePolicyRelationshipFields(mergedHtml, record);
        }

        return mergedHtml;
    }

    /**
     * @description Merges fields from a Map
     * @param htmlTemplate The HTML template
     * @param objectName The name of the object
     * @param dataMap The map containing field data
     * @return String The merged HTML
     */
    private static String mergeMapFields(String htmlTemplate, String objectName, Map<String, Object> dataMap) {
        String mergedHtml = htmlTemplate;

        for (String fieldName : dataMap.keySet()) {
            Object fieldValue = dataMap.get(fieldName);
            String mergeField = '{!' + objectName + '.' + fieldName + '}';
            String displayValue = formatFieldValue(fieldValue);
            mergedHtml = mergedHtml.replace(mergeField, displayValue);
        }

        return mergedHtml;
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
     * @description Gets all available merge fields for an object based on SObject schema
     * @param objectName The name of the object
     * @return List<Map<String, Object>> List of available merge fields
     */
    public static List<Map<String, Object>> getAvailableMergeFields(String objectName) {
        List<Map<String, Object>> mergeFields = new List<Map<String, Object>>();

        try {
            // Handle System fields separately
            if (objectName == 'System') {
                return getSystemMergeFields();
            }

            // Get SObject type and describe fields
            Schema.SObjectType objectType = getSObjectType(objectName);
            if (objectType == null) {
                return mergeFields;
            }

            Map<String, Schema.SObjectField> fieldMap = objectType.getDescribe().fields.getMap();

            for (String fieldName : fieldMap.keySet()) {
                Schema.SObjectField field = fieldMap.get(fieldName);
                Schema.DescribeFieldResult fieldDescribe = field.getDescribe();

                // Skip non-accessible fields
                if (!fieldDescribe.isAccessible()) {
                    continue;
                }

                Map<String, Object> fieldInfo = new Map<String, Object>();
                fieldInfo.put('value', '{!' + objectName + '.' + fieldName + '}');
                fieldInfo.put('label', fieldDescribe.getLabel());
                fieldInfo.put('type', objectName);
                fieldInfo.put('icon', getFieldIcon(objectName));
                mergeFields.add(fieldInfo);
            }

            // Add relationship fields for Policy object
            if (objectName == 'VRNA__Policy__c') {
                mergeFields.addAll(getPolicyRelationshipFields());
            }
        } catch (Exception e) {
            // If schema access fails, return empty list
            Logger.error('Error getting merge fields for ' + objectName + ': ' + e.getMessage());
        }

        return mergeFields;
    }

    /**
     * @description Gets SObject type from object name
     * @param objectName The name of the object
     * @return Schema.SObjectType The SObject type
     */
    private static Schema.SObjectType getSObjectType(String objectName) {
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
    private static List<Map<String, Object>> getSystemMergeFields() {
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
     * @description Merges Policy relationship fields
     * @param htmlTemplate The HTML template
     * @param policyRecord The Policy record
     * @return String The merged HTML
     */
    private static String mergePolicyRelationshipFields(String htmlTemplate, SObject policyRecord) {
        String mergedHtml = htmlTemplate;

        try {
            // Primary Producer relationship fields
            SObject primaryProducer = policyRecord.getSObject('VRNA__Primary_Producer__r');
            if (primaryProducer != null) {
                mergedHtml = mergeRelationshipFields(
                    mergedHtml,
                    'VRNA__Policy__c.VRNA__Primary_Producer__r',
                    primaryProducer
                );
            }

            // Account Manager relationship fields
            SObject accountManager = policyRecord.getSObject('VRNA__Account_Manager__r');
            if (accountManager != null) {
                mergedHtml = mergeRelationshipFields(
                    mergedHtml,
                    'VRNA__Policy__c.VRNA__Account_Manager__r',
                    accountManager
                );
            }

            // Customer Service Representative relationship fields
            SObject csr = policyRecord.getSObject('Customer_Service_Representative__r');
            if (csr != null) {
                mergedHtml = mergeRelationshipFields(
                    mergedHtml,
                    'VRNA__Policy__c.Customer_Service_Representative__r',
                    csr
                );
            }
        } catch (Exception e) {
            Logger.warn('Error merging policy relationship fields: ' + e.getMessage());
        }

        return mergedHtml;
    }

    /**
     * @description Merges relationship fields from a related SObject
     * @param htmlTemplate The HTML template
     * @param relationshipPath The relationship path (e.g., 'VRNA__Policy__c.VRNA__Primary_Producer__r')
     * @param relatedRecord The related SObject record
     * @return String The merged HTML
     */
    private static String mergeRelationshipFields(String htmlTemplate, String relationshipPath, SObject relatedRecord) {
        String mergedHtml = htmlTemplate;

        if (relatedRecord == null) {
            return mergedHtml;
        }

        Map<String, Object> fieldMap = relatedRecord.getPopulatedFieldsAsMap();

        for (String fieldName : fieldMap.keySet()) {
            Object fieldValue = fieldMap.get(fieldName);
            String mergeField = '{!' + relationshipPath + '.' + fieldName + '}';
            String displayValue = formatFieldValue(fieldValue);
            mergedHtml = mergedHtml.replace(mergeField, displayValue);
        }

        return mergedHtml;
    }

    /**
     * @description Gets Policy relationship fields (Primary Producer, Account Manager, CSR)
     * @return List<Map<String, Object>> List of relationship merge fields
     */
    private static List<Map<String, Object>> getPolicyRelationshipFields() {
        List<Map<String, Object>> relationshipFields = new List<Map<String, Object>>();

        // Primary Producer fields
        relationshipFields.add(
            createRelationshipField('VRNA__Primary_Producer__c', 'Primary Producer', 'utility:user')
        );
        relationshipFields.add(
            createRelationshipField('VRNA__Primary_Producer__r.Name', 'Primary Producer Name', 'utility:user')
        );
        relationshipFields.add(
            createRelationshipField('VRNA__Primary_Producer__r.Email', 'Primary Producer Email', 'utility:user')
        );
        relationshipFields.add(
            createRelationshipField('VRNA__Primary_Producer__r.Phone', 'Primary Producer Phone', 'utility:user')
        );
        relationshipFields.add(
            createRelationshipField(
                'VRNA__Primary_Producer__r.FirstName',
                'Primary Producer First Name',
                'utility:user'
            )
        );
        relationshipFields.add(
            createRelationshipField('VRNA__Primary_Producer__r.LastName', 'Primary Producer Last Name', 'utility:user')
        );

        // Account Manager fields
        relationshipFields.add(createRelationshipField('VRNA__Account_Manager__c', 'Account Manager', 'utility:user'));
        relationshipFields.add(
            createRelationshipField('VRNA__Account_Manager__r.Name', 'Account Manager Name', 'utility:user')
        );
        relationshipFields.add(
            createRelationshipField('VRNA__Account_Manager__r.Email', 'Account Manager Email', 'utility:user')
        );
        relationshipFields.add(
            createRelationshipField('VRNA__Account_Manager__r.Phone', 'Account Manager Phone', 'utility:user')
        );
        relationshipFields.add(
            createRelationshipField('VRNA__Account_Manager__r.FirstName', 'Account Manager First Name', 'utility:user')
        );
        relationshipFields.add(
            createRelationshipField('VRNA__Account_Manager__r.LastName', 'Account Manager Last Name', 'utility:user')
        );

        // Customer Service Representative (CSR) fields
        relationshipFields.add(
            createRelationshipField(
                'Customer_Service_Representative__c',
                'Customer Service Representative',
                'utility:user'
            )
        );
        relationshipFields.add(
            createRelationshipField('Customer_Service_Representative__r.Name', 'CSR Name', 'utility:user')
        );
        relationshipFields.add(
            createRelationshipField('Customer_Service_Representative__r.Email', 'CSR Email', 'utility:user')
        );
        relationshipFields.add(
            createRelationshipField('Customer_Service_Representative__r.Phone', 'CSR Phone', 'utility:user')
        );
        relationshipFields.add(
            createRelationshipField('Customer_Service_Representative__r.FirstName', 'CSR First Name', 'utility:user')
        );
        relationshipFields.add(
            createRelationshipField('Customer_Service_Representative__r.LastName', 'CSR Last Name', 'utility:user')
        );

        return relationshipFields;
    }

    /**
     * @description Creates a relationship field entry
     * @param fieldName The field name
     * @param fieldLabel The field label
     * @param iconName The icon name
     * @return Map<String, Object> The field information map
     */
    private static Map<String, Object> createRelationshipField(String fieldName, String fieldLabel, String iconName) {
        Map<String, Object> fieldInfo = new Map<String, Object>();
        fieldInfo.put('value', '{!VRNA__Policy__c.' + fieldName + '}');
        fieldInfo.put('label', fieldLabel);
        fieldInfo.put('type', 'VRNA__Policy__c');
        fieldInfo.put('icon', iconName);
        return fieldInfo;
    }

    /**
     * @description Gets the appropriate icon for an object
     * @param objectName The name of the object
     * @return String The icon name
     */
    private static String getFieldIcon(String objectName) {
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
