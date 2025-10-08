/**
 * @description Helper class for building dynamic field lists
 *              Handles field collection and formatting for automation queries
 * @author Renegade
 */
public with sharing class RI_CommAutomationFieldBuilder {
    /**
     * @description Set of safe system fields that can be included in queries
     */
    private static final Set<String> SAFE_SYSTEM_FIELDS = new Set<String>{
        'Id',
        'Name',
        'CreatedDate',
        'LastModifiedDate',
        'LastActivityDate',
        'OwnerId',
        'IsDeleted',
        'AccountId',
        'Email',
        'Phone',
        'FirstName',
        'LastName',
        'Title',
        'Department',
        // Policy-specific lookup fields that are commonly accessed
        'VRNA__Primary_Producer__c',
        'VRNA__Account_Manager__c',
        'VRNA__Account__c',
        'Customer_Service_Representative__c',
        'VRNA__Sub_Producer__c',
        'Remarketing_Specialist__c',
        'Quote_Requestor__c',
        'Quote_Specialist__c',
        'Primary_Contact__c',
        'Risk_Profile__c',
        'Related_Branch__c',
        'Claimed_By__c',
        // Policy information fields commonly used in email templates
        'VRNA__Policy_Number__c',
        'VRNA__Effective_Date__c',
        'VRNA__Expiration_Date__c',
        'Date_Bound__c',
        'VRNA__Policy_Type__c',
        'VRNA__Status__c',
        'VRNA__Initial_Premium_Amount__c',
        'VRNA__Annualized_Premium__c',
        // Additional Policy fields found in email templates
        'VRNA__Billing_Company__c',
        'VRNA__Issuing_Carrier__c',
        'VRNA__Department__c',
        'VRNA__Branch__c',
        'VRNA__Policy_Issuing_State_picklist__c',
        'VRNA__Agency_Code__c',
        'VRNA__Billing_Type__c',
        'Payment_Type__c',
        'Approval_Status__c',
        'VRNA__Address_1__c',
        'VRNA__City__c',
        'VRNA__Postal_Code__c',
        'Is_Claimable__c',
        'Is_Policy_Claimed__c',
        'Claimed_By__c',
        'Link',
        'Agency_Phones__c',
        'Agency_Timings__c',
        'Online_Request_Url__c',
        'VRNA__Prior_Expired_Policy__c',
        'VRNA__Superseded_By__c',
        'Account_First_Name__c',
        'Account_Manager_Email__c',
        'Account_Manager_Phone__c'
    };

    /**
     * @description Set of relationship fields that should be included in queries
     */
    private static final Set<String> POLICY_RELATIONSHIP_FIELDS = new Set<String>{
        'VRNA__Account__r.Name',
        'VRNA__Account__r.Id',
        'VRNA__Account__r.VRNA__Email__c',
        'VRNA__Account__r.Phone',
        'VRNA__Account__r.BillingStreet',
        'VRNA__Account__r.BillingCity',
        'VRNA__Account__r.BillingState',
        'VRNA__Account__r.BillingPostalCode',
        'VRNA__Account__r.BillingCountry',
        // User relationship fields for merge fields
        'VRNA__Primary_Producer__r.Id',
        'VRNA__Primary_Producer__r.Name',
        'VRNA__Primary_Producer__r.FirstName',
        'VRNA__Primary_Producer__r.LastName',
        'VRNA__Primary_Producer__r.Email',
        'VRNA__Primary_Producer__r.Phone',
        'VRNA__Primary_Producer__r.Title',
        'VRNA__Account_Manager__r.Id',
        'VRNA__Account_Manager__r.Name',
        'VRNA__Account_Manager__r.FirstName',
        'VRNA__Account_Manager__r.LastName',
        'VRNA__Account_Manager__r.Email',
        'VRNA__Account_Manager__r.Phone',
        'VRNA__Account_Manager__r.Title',
        'Customer_Service_Representative__r.Id',
        'Customer_Service_Representative__r.Name',
        'Customer_Service_Representative__r.FirstName',
        'Customer_Service_Representative__r.LastName',
        'Customer_Service_Representative__r.Email',
        'Customer_Service_Representative__r.Phone',
        'Customer_Service_Representative__r.Title',
        // Additional relationship fields found in email templates
        'VRNA__Billing_Company__r.Name',
        'VRNA__Billing_Company__r.Payment_Link__c',
        'VRNA__Issuing_Carrier__r.Name',
        'VRNA__Superseded_By__r.Outreach_URL__c',
        'VRNA__Prior_Expired_Policy__r.VRNA__Initial_Premium_Amount__c',
        'VRNA__Sub_Producer__r.Name',
        'VRNA__Sub_Producer__r.Email',
        'VRNA__Sub_Producer__r.Phone',
        'Remarketing_Specialist__r.Name',
        'Remarketing_Specialist__r.Email',
        'Remarketing_Specialist__r.Phone',
        'Quote_Requestor__r.Name',
        'Quote_Requestor__r.Email',
        'Quote_Specialist__r.Name',
        'Quote_Specialist__r.Email',
        'Claimed_By__r.Name',
        'Claimed_By__r.Email'
    };

    /**
     * @description Gets the set of Policy relationship fields for use in merge templates
     * @return Set<String> Set of relationship field names
     */
    public static Set<String> getPolicyRelationshipFields() {
        return POLICY_RELATIONSHIP_FIELDS;
    }

    /**
     * @description Gets the set of safe system fields for filtering
     * @return Set<String> Set of safe system field names
     */
    public static Set<String> getSafeSystemFields() {
        return SAFE_SYSTEM_FIELDS;
    }

    /**
     * @description Gets user-friendly label for a field name
     * @param fieldName The API field name
     * @return String User-friendly label
     */
    public static String getFieldLabel(String fieldName) {
        // Map of field names to user-friendly labels
        Map<String, String> fieldLabels = new Map<String, String>{
            // Account relationship fields
            'VRNA__Account__r.Name' => 'Account Name',
            'VRNA__Account__r.Id' => 'Account ID',
            'VRNA__Account__r.VRNA__Email__c' => 'Account Email',
            'VRNA__Account__r.Phone' => 'Account Phone',
            'VRNA__Account__r.BillingStreet' => 'Account Billing Street',
            'VRNA__Account__r.BillingCity' => 'Account Billing City',
            'VRNA__Account__r.BillingState' => 'Account Billing State',
            'VRNA__Account__r.BillingPostalCode' => 'Account Billing Postal Code',
            'VRNA__Account__r.BillingCountry' => 'Account Billing Country',
            // Primary Producer relationship fields
            'VRNA__Primary_Producer__r.Id' => 'Primary Producer ID',
            'VRNA__Primary_Producer__r.Name' => 'Primary Producer Name',
            'VRNA__Primary_Producer__r.FirstName' => 'Primary Producer First Name',
            'VRNA__Primary_Producer__r.LastName' => 'Primary Producer Last Name',
            'VRNA__Primary_Producer__r.Email' => 'Primary Producer Email',
            'VRNA__Primary_Producer__r.Phone' => 'Primary Producer Phone',
            'VRNA__Primary_Producer__r.Title' => 'Primary Producer Title',
            // Account Manager relationship fields
            'VRNA__Account_Manager__r.Id' => 'Account Manager ID',
            'VRNA__Account_Manager__r.Name' => 'Account Manager Name',
            'VRNA__Account_Manager__r.FirstName' => 'Account Manager First Name',
            'VRNA__Account_Manager__r.LastName' => 'Account Manager Last Name',
            'VRNA__Account_Manager__r.Email' => 'Account Manager Email',
            'VRNA__Account_Manager__r.Phone' => 'Account Manager Phone',
            'VRNA__Account_Manager__r.Title' => 'Account Manager Title',
            // CSR relationship fields
            'Customer_Service_Representative__r.Id' => 'CSR ID',
            'Customer_Service_Representative__r.Name' => 'CSR Name',
            'Customer_Service_Representative__r.FirstName' => 'CSR First Name',
            'Customer_Service_Representative__r.LastName' => 'CSR Last Name',
            'Customer_Service_Representative__r.Email' => 'CSR Email',
            'Customer_Service_Representative__r.Phone' => 'CSR Phone',
            'Customer_Service_Representative__r.Title' => 'CSR Title',
            // Billing Company relationship fields
            'VRNA__Billing_Company__r.Name' => 'Billing Company Name',
            'VRNA__Billing_Company__r.Payment_Link__c' => 'Payment Link',
            // Issuing Carrier relationship fields
            'VRNA__Issuing_Carrier__r.Name' => 'Issuing Carrier Name',
            // Policy relationship fields
            'VRNA__Superseded_By__r.Outreach_URL__c' => 'Superseded Policy Outreach URL',
            'VRNA__Prior_Expired_Policy__r.VRNA__Initial_Premium_Amount__c' => 'Prior Policy Premium',
            // Primary Contact relationship fields
            'Primary_Contact__r.Id' => 'Primary Contact ID',
            'Primary_Contact__r.Name' => 'Primary Contact Name',
            'Primary_Contact__r.FirstName' => 'Primary Contact First Name',
            'Primary_Contact__r.LastName' => 'Primary Contact Last Name',
            'Primary_Contact__r.Email' => 'Primary Contact Email',
            'Primary_Contact__r.Phone' => 'Primary Contact Phone',
            // Sub-Producer relationship fields
            'VRNA__Sub_Producer__r.Name' => 'Sub-Producer Name',
            'VRNA__Sub_Producer__r.Email' => 'Sub-Producer Email',
            'VRNA__Sub_Producer__r.Phone' => 'Sub-Producer Phone',
            // Remarketing Specialist relationship fields
            'Remarketing_Specialist__r.Name' => 'Remarketing Specialist Name',
            'Remarketing_Specialist__r.Email' => 'Remarketing Specialist Email',
            'Remarketing_Specialist__r.Phone' => 'Remarketing Specialist Phone',
            // Quote Requestor relationship fields
            'Quote_Requestor__r.Name' => 'Quote Requestor Name',
            'Quote_Requestor__r.Email' => 'Quote Requestor Email',
            // Quote Specialist relationship fields
            'Quote_Specialist__r.Name' => 'Quote Specialist Name',
            'Quote_Specialist__r.Email' => 'Quote Specialist Email',
            // Claimed By relationship fields
            'Claimed_By__r.Name' => 'Claimed By Name',
            'Claimed_By__r.Email' => 'Claimed By Email'
        };

        return fieldLabels.containsKey(fieldName) ? fieldLabels.get(fieldName) : fieldName;
    }

    /**
     * @description Gets appropriate icon for a relationship field based on its type
     * @param fieldName The API field name
     * @return String Icon name
     */
    public static String getRelationshipFieldIcon(String fieldName) {
        if (fieldName.contains('__r.')) {
            if (fieldName.contains('VRNA__Account__r') || fieldName.contains('Primary_Contact__r')) {
                return 'standard:account';
            } else if (
                fieldName.contains('__r.') &&
                (fieldName.contains('Producer') ||
                fieldName.contains('Manager') ||
                fieldName.contains('Representative') ||
                fieldName.contains('Specialist') ||
                fieldName.contains('Requestor') ||
                fieldName.contains('Claimed_By'))
            ) {
                return 'utility:user';
            } else if (fieldName.contains('Billing_Company') || fieldName.contains('Issuing_Carrier')) {
                return 'standard:account';
            } else {
                return 'utility:link';
            }
        }
        return 'utility:link';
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

            Map<String, Schema.SObjectField> fieldMap = objectType.getDescribe().fields.getMap();
            Set<String> fieldNames = collectAccessibleFields(fieldMap);

            // Add relationship fields for Policy objects
            if (objectName == 'VRNA__Policy__c') {
                fieldNames.addAll(POLICY_RELATIONSHIP_FIELDS);
            }

            return formatFieldList(fieldNames);
        } catch (Exception e) {
            Logger.warn('buildDynamicFieldList: Error getting fields for ' + objectName + ': ' + e.getMessage());
            return 'Id';
        }
    }

    /**
     * @description Collects accessible field names from field map
     * @param fieldMap Map of field names to Schema.SObjectField
     * @return Set<String> Set of accessible field names
     */
    private static Set<String> collectAccessibleFields(Map<String, Schema.SObjectField> fieldMap) {
        Set<String> fieldNames = new Set<String>();

        for (String fieldName : fieldMap.keySet()) {
            Schema.SObjectField field = fieldMap.get(fieldName);
            Schema.DescribeFieldResult fieldDescribe = field.getDescribe();

            if (!fieldDescribe.isAccessible()) {
                continue;
            }

            if (shouldIncludeField(fieldName, fieldDescribe)) {
                fieldNames.add(fieldName);
            }
        }

        return fieldNames;
    }

    /**
     * @description Determines if a field should be included in the field list
     * @param fieldName The field name
     * @param fieldDescribe The field describe result
     * @return Boolean True if field should be included
     */
    private static Boolean shouldIncludeField(String fieldName, Schema.DescribeFieldResult fieldDescribe) {
        if (fieldDescribe.isCustom()) {
            return true; // Include all custom fields
        }

        // Always include critical fields for all objects
        if (fieldName == 'OwnerId' || fieldName == 'Name') {
            return true;
        }

        return SAFE_SYSTEM_FIELDS.contains(fieldName);
    }

    /**
     * @description Formats the field list with proper ordering
     * @param fieldNames Set of field names
     * @return String Comma-separated field list
     */
    private static String formatFieldList(Set<String> fieldNames) {
        // Always ensure Id is included
        fieldNames.add('Id');

        // Convert to list and sort
        List<String> sortedFields = new List<String>(fieldNames);
        sortedFields.sort();

        // Ensure Id is first
        if (sortedFields.contains('Id')) {
            sortedFields.remove(sortedFields.indexOf('Id'));
            sortedFields.add(0, 'Id');
        }

        return String.join(sortedFields, ', ');
    }
}
