/**
 * @description Helper class for RI_FieldMerger to reduce complexity
 * Handles field merging, formatting, and relationship processing
 */
public class RI_FieldMergerHelper {
    /**
     * @description Merges fields from an SObject
     * @param htmlTemplate The HTML template
     * @param objectName The name of the object (e.g., 'Contact', 'VRNA__Policy__c')
     * @param record The SObject record
     * @return String The merged HTML
     */
    public static String mergeSObjectFields(String htmlTemplate, String objectName, SObject record) {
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
            String displayValue = RI_FieldMerger.formatFieldValue(fieldValue);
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
    public static String mergeMapFields(String htmlTemplate, String objectName, Map<String, Object> dataMap) {
        String mergedHtml = htmlTemplate;

        for (String fieldName : dataMap.keySet()) {
            Object fieldValue = dataMap.get(fieldName);
            String mergeField = '{!' + objectName + '.' + fieldName + '}';
            String displayValue = RI_FieldMerger.formatFieldValue(fieldValue);
            mergedHtml = mergedHtml.replace(mergeField, displayValue);
        }

        return mergedHtml;
    }

    /**
     * @description Merges Policy relationship fields
     * @param htmlTemplate The HTML template
     * @param policyRecord The Policy record
     * @return String The merged HTML
     */
    public static String mergePolicyRelationshipFields(String htmlTemplate, SObject policyRecord) {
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
    public static String mergeRelationshipFields(String htmlTemplate, String relationshipPath, SObject relatedRecord) {
        String mergedHtml = htmlTemplate;

        if (relatedRecord == null) {
            return mergedHtml;
        }

        Map<String, Object> fieldMap = relatedRecord.getPopulatedFieldsAsMap();

        for (String fieldName : fieldMap.keySet()) {
            Object fieldValue = fieldMap.get(fieldName);
            String mergeField = '{!' + relationshipPath + '.' + fieldName + '}';
            String displayValue = RI_FieldMerger.formatFieldValue(fieldValue);
            mergedHtml = mergedHtml.replace(mergeField, displayValue);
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
     * @description Gets Policy relationship fields (Primary Producer, Account Manager, CSR)
     * @return List<Map<String, Object>> List of relationship merge fields
     */
    public static List<Map<String, Object>> getPolicyRelationshipFields() {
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
    public static Map<String, Object> createRelationshipField(String fieldName, String fieldLabel, String iconName) {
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
