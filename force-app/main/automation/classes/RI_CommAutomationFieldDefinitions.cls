/**
 * @description Centralized field definitions for all objects used in communication automation
 *              This class contains all field lists used by email composer and batch triggers
 * @author Renegade
 * @date 2025
 */
public with sharing class RI_CommAutomationFieldDefinitions {
    /**
     * @description Map of Policy fields that can be included in queries (includes relationship fields)
     * Key: Field API Name, Value: Field Label
     */
    public static final Map<String, String> POLICY_FIELDS = new Map<String, String>{
        // Standard fields
        'Id' => 'ID',
        'Name' => 'Policy Name',
        'CreatedDate' => 'Created Date',
        'LastModifiedDate' => 'Last Modified Date',
        //'OwnerId' => 'Owner ID',
        //'IsDeleted' => 'Deleted',
        // Policy-specific lookup fields that are commonly accessed
        //'VRNA__Account__c' => 'Account',
        //'Customer_Service_Representative__c' => 'Customer Service Representative',
        'VRNA__Sub_Producer__r.Name' => 'Sub Producer',
        //'Remarketing_Specialist__c' => 'Remarketing Specialist',
        //'Quote_Requestor__c' => 'Quote Requestor',
        //'Quote_Specialist__c' => 'Quote Specialist',
        // 'Primary_Contact__c' => 'Primary Contact',
        //'Risk_Profile__c' => 'Risk Profile',
        //'Related_Branch__c' => 'Related Branch',
        //'Claimed_By__c' => 'Claimed By',
        // Policy information fields commonly used in email templates
        'VRNA__Policy_Number__c' => 'Policy Number',
        'VRNA__Effective_Date__c' => 'Effective Date',
        'VRNA__Expiration_Date__c' => 'Expiration Date',
        'VRNA__Cancellation_Date__c' => 'Cancellation Date',
        'Date_Bound__c' => 'Date Bound',
        'VRNA__Policy_Type__c' => 'Policy Type',
        'VRNA__Status__c' => 'Status',
        'VRNA__Initial_Premium_Amount__c' => 'Initial Premium Amount',
        'VRNA__Annualized_Premium__c' => 'Annualized Premium',
        // Additional Policy fields found in email templates
        'VRNA__Issuing_Carrier__r.Name' => 'Issuing Carrier',
        'VRNA__Department__c' => 'Department',
        'VRNA__Branch__c' => 'Branch',
        'VRNA__House__c' => 'House',
        'VRNA__Policy_Issuing_State_picklist__c' => 'Policy Issuing State',
        'VRNA__Agency_Code__c' => 'Agency Code',
        'VRNA__Billing_Type__c' => 'Billing Type',
        'Payment_Type__c' => 'Payment Type',
        //'Approval_Status__c' => 'Approval Status',
        'VRNA__Address_1__c' => 'Address 1',
        'VRNA__City__c' => 'City',
        'VRNA__Postal_Code__c' => 'Postal Code',
        'VRNA__Prior_Expired_Policy__r.Name' => 'Prior Expired Policy',
        'VRNA__Prior_Expired_Policy__r.VRNA__Policy_Number__c' => 'Prior Expired Policy Number',
        'VRNA__Prior_Expired_Policy__r.VRNA__Effective_Date__c' => 'Prior Expired Policy Effective Date',
        'VRNA__Prior_Expired_Policy__r.VRNA__Expiration_Date__c' => 'Prior Expired Policy Expiration Date',
        'VRNA__Prior_Expired_Policy__r.VRNA__Status__c' => 'Prior Expired Policy Status',
        'VRNA__Prior_Expired_Policy__r.VRNA__Initial_Premium_Amount__c' => 'Prior Expired Policy Initial Premium Amount',
        'VRNA__Prior_Expired_Policy__r.VRNA__Annualized_Premium__c' => 'Prior Expired Policy Annualized Premium',
        'VRNA__Prior_Expired_Policy__r.VRNA__Billing_Company__r.Name' => 'Prior Expired Policy Billing Company',
        'VRNA__Prior_Expired_Policy__r.VRNA__Issuing_Carrier__r.Name' => 'Prior Expired Policy Issuing Carrier',
        'VRNA__Prior_Expired_Policy__r.VRNA__Department__c' => 'Prior Expired Policy Department',
        'VRNA__Prior_Expired_Policy__r.VRNA__Branch__c' => 'Prior Expired Policy Branch',
        'VRNA__Prior_Expired_Policy__r.VRNA__House__c' => 'Prior Expired Policy House',
        'VRNA__Prior_Expired_Policy__r.VRNA__Policy_Issuing_State_picklist__c' => 'Prior Expired Policy Issuing State',
        'VRNA__Prior_Expired_Policy__r.VRNA__Agency_Code__c' => 'Prior Expired Policy Agency Code',
        'VRNA__Prior_Expired_Policy__r.VRNA__Billing_Type__c' => 'Prior Expired Policy Billing Type',
        'VRNA__Prior_Expired_Policy__r.Payment_Type__c' => 'Prior Expired Policy Payment Type',
        'VRNA__Prior_Expired_Policy__r.VRNA__Address_1__c' => 'Prior Expired Policy Address 1',
        'VRNA__Prior_Expired_Policy__r.VRNA__City__c' => 'Prior Expired Policy City',
        'VRNA__Superseded_By__r.Name' => 'Superseded By',
        'VRNA__Superseded_By__r.VRNA__Policy_Number__c' => 'Superseded By Policy Number',
        'VRNA__Superseded_By__r.VRNA__Effective_Date__c' => 'Superseded By Effective Date',
        'VRNA__Superseded_By__r.VRNA__Expiration_Date__c' => 'Superseded By Expiration Date',
        'VRNA__Superseded_By__r.VRNA__Status__c' => 'Superseded By Status',
        'VRNA__Superseded_By__r.VRNA__Initial_Premium_Amount__c' => 'Superseded By Initial Premium Amount',
        'VRNA__Superseded_By__r.VRNA__Annualized_Premium__c' => 'Superseded By Annualized Premium',
        'VRNA__Superseded_By__r.VRNA__Billing_Company__r.Name' => 'Superseded By Billing Company',
        'VRNA__Superseded_By__r.VRNA__Issuing_Carrier__r.Name' => 'Superseded By Issuing Carrier',
        'VRNA__Superseded_By__r.VRNA__Department__c' => 'Superseded By Department',
        'VRNA__Superseded_By__r.VRNA__Branch__c' => 'Superseded By Branch',
        'VRNA__Superseded_By__r.VRNA__House__c' => 'Superseded By House',
        'VRNA__Superseded_By__r.VRNA__Policy_Issuing_State_picklist__c' => 'Superseded By Issuing State',
        'VRNA__Superseded_By__r.VRNA__Agency_Code__c' => 'Superseded By Agency Code',
        'VRNA__Superseded_By__r.VRNA__Billing_Type__c' => 'Superseded By Billing Type',
        'VRNA__Superseded_By__r.Payment_Type__c' => 'Superseded By Payment Type',
        'VRNA__Superseded_By__r.VRNA__Address_1__c' => 'Superseded By Address 1',
        'VRNA__Superseded_By__r.VRNA__City__c' => 'Superseded By City',
        'VRNA__Superseded_By__r.VRNA__Postal_Code__c' => 'Superseded By Postal Code',
        'VRNA__Superseded_By__r.VRNA__Prior_Expired_Policy__r.Name' => 'Superseded By Prior Expired Policy',
        'VRNA__Superseded_By__r.VRNA__Prior_Expired_Policy__r.VRNA__Policy_Number__c' => 'Superseded By Prior Expired Policy Number',
        'VRNA__Superseded_By__r.VRNA__Prior_Expired_Policy__r.VRNA__Effective_Date__c' => 'Superseded By Prior Expired Policy Effective Date',
        // Policy relationship fields (these are part of Policy object)
        'VRNA__Account__r.Name' => 'Account Name',
        //'VRNA__Account__r.Id' => 'Account ID',
        'VRNA__Account__r.VRNA__Email__c' => 'Account Email',
        'VRNA__Account__r.Phone' => 'Account Phone',
        'VRNA__Account__r.BillingStreet' => 'Account Billing Street',
        'VRNA__Account__r.BillingCity' => 'Account Billing City',
        'VRNA__Account__r.BillingState' => 'Account Billing State',
        'VRNA__Account__r.BillingPostalCode' => 'Account Billing Postal Code',
        'VRNA__Account__r.BillingCountry' => 'Account Billing Country',
        'VRNA__Account__r.VRNA__First_Name__c' => 'Account First Name',
        'VRNA__Account__r.VRNA__Last_Name__c' => 'Account Last Name',
        // User relationship fields for merge fields
        //'VRNA__Primary_Producer__r.Id' => 'Primary Producer ID',
        'VRNA__Primary_Producer__r.Name' => 'Primary Producer Name',
        'VRNA__Primary_Producer__r.FirstName' => 'Primary Producer First Name',
        'VRNA__Primary_Producer__r.LastName' => 'Primary Producer Last Name',
        'VRNA__Primary_Producer__r.Email' => 'Primary Producer Email',
        'VRNA__Primary_Producer__r.Phone' => 'Primary Producer Phone',
        'VRNA__Primary_Producer__r.Title' => 'Primary Producer Title',
        //'VRNA__Account_Manager__r.Id' => 'Account Manager ID',
        'VRNA__Account_Manager__r.Name' => 'Account Manager Name',
        'VRNA__Account_Manager__r.FirstName' => 'Account Manager First Name',
        'VRNA__Account_Manager__r.LastName' => 'Account Manager Last Name',
        'VRNA__Account_Manager__r.Email' => 'Account Manager Email',
        'VRNA__Account_Manager__r.Phone' => 'Account Manager Phone',
        'VRNA__Account_Manager__r.Title' => 'Account Manager Title',
        //'Customer_Service_Representative__r.Id' => 'CSR ID',
        'Customer_Service_Representative__r.Name' => 'CSR Name',
        'Customer_Service_Representative__r.FirstName' => 'CSR First Name',
        'Customer_Service_Representative__r.LastName' => 'CSR Last Name',
        'Customer_Service_Representative__r.Email' => 'CSR Email',
        'Customer_Service_Representative__r.Phone' => 'CSR Phone',
        'Customer_Service_Representative__r.Title' => 'CSR Title',
        // Additional relationship fields found in email templates
        'VRNA__Billing_Company__r.Name' => 'Billing Company Name',
        'VRNA__Billing_Company__r.Payment_Link__c' => 'Payment Link',
        'VRNA__Issuing_Carrier__r.Name' => 'Issuing Carrier Name',
        'VRNA__Sub_Producer__r.Name' => 'Sub Producer Name',
        'VRNA__Sub_Producer__r.VRNA__Email__c' => 'Sub Producer Email',
        'VRNA__Sub_Producer__r.Phone' => 'Sub Producer Phone',
        'Remarketing_Specialist__r.Name' => 'Remarketing Specialist Name',
        'Remarketing_Specialist__r.Email' => 'Remarketing Specialist Email',
        'Remarketing_Specialist__r.Phone' => 'Remarketing Specialist Phone'
    };

    /**
     * @description Map of Contact fields that can be included in queries
     * Key: Field API Name, Value: Field Label
     */
    public static final Map<String, String> CONTACT_FIELDS = new Map<String, String>{
        'Id' => 'ID',
        'Name' => 'Full Name',
        'FirstName' => 'First Name',
        'LastName' => 'Last Name',
        'Email' => 'Email',
        'Phone' => 'Phone',
        'MailingStreet' => 'Mailing Street',
        'MailingCity' => 'Mailing City',
        'MailingState' => 'Mailing State',
        'MailingPostalCode' => 'Mailing Postal Code',
        'MailingCountry' => 'Mailing Country',
        'AccountId' => 'Account ID',
        'Title' => 'Title',
        'MobilePhone' => 'Mobile Phone',
        'HomePhone' => 'Home Phone',
        'OtherPhone' => 'Other Phone',
        'Fax' => 'Fax',
        'MailingAddress' => 'Mailing Address',
        'Birthdate' => 'Birthdate',
        'CreatedDate' => 'Created Date',
        'LastModifiedDate' => 'Last Modified Date'
    };

    /**
     * @description Map of User fields that can be included in queries
     * Key: Field API Name, Value: Field Label
     */
    public static final Map<String, String> USER_FIELDS = new Map<String, String>{
        'Id' => 'ID',
        'Name' => 'Full Name',
        'FirstName' => 'First Name',
        'LastName' => 'Last Name',
        'Email' => 'Email',
        'Phone' => 'Phone',
        'Title' => 'Title',
        'Department' => 'Department',
        'Username' => 'Username',
        'IsActive' => 'Active',
        'MobilePhone' => 'Mobile Phone',
        'CreatedDate' => 'Created Date',
        'LastModifiedDate' => 'Last Modified Date'
    };

    /**
     * @description Map of Account fields that can be included in queries
     * Key: Field API Name, Value: Field Label
     */
    public static final Map<String, String> ACCOUNT_FIELDS = new Map<String, String>{
        // Standard fields
        //'Id' => 'ID',
        'Name' => 'Account Name',
        'Phone' => 'Phone',
        'Website' => 'Website',
        'Industry' => 'Industry',
        'Type' => 'Account Type',
        'OwnerId' => 'Owner ID',
        //'IsDeleted' => 'Deleted',
        //'LastActivityDate' => 'Last Activity Date',
        'CreatedDate' => 'Created Date',
        'LastModifiedDate' => 'Last Modified Date',
        'Insured_Short_Payment_Link__c' => 'Insured Short Payment Link',
        // Billing address fields
        'BillingStreet' => 'Billing Street',
        'BillingCity' => 'Billing City',
        'BillingState' => 'Billing State',
        'BillingPostalCode' => 'Billing Postal Code',
        'BillingCountry' => 'Billing Country',
        // Shipping address fields
        'ShippingStreet' => 'Shipping Street',
        'ShippingCity' => 'Shipping City',
        'ShippingState' => 'Shipping State',
        'ShippingPostalCode' => 'Shipping Postal Code',
        'ShippingCountry' => 'Shipping Country',
        // Custom fields
        'VRNA__Email__c' => 'Email',
        'VRNA__First_Name__c' => 'First Name',
        'VRNA__Last_Name__c' => 'Last Name',
        // Account-specific lookup fields
        'Trucking_Account_Manager__c' => 'Trucking Account Manager',
        'VRNA__Primary_EB_Producer__c' => 'Primary EB Producer',
        'VRNA__Sub_Producer__r.Name' => 'Sub Producer',
        'VRNA__Sub_Producer__r.VRNA__Email__c' => 'Sub Producer Email',
        'VRNA__Sub_Producer__r.Phone' => 'Sub Producer Phone',
        'Field_Marketing_Representative__c' => 'Field Marketing Representative',
        // Automation fields
        'Automated_Insured_Communication__c' => 'Automated Insured Communication',
        // Account relationship fields for merge fields
        //'VRNA__Primary_Producer__r.Id' => 'Primary Producer ID',
        'VRNA__Primary_Producer__r.Name' => 'Primary Producer Name',
        'VRNA__Primary_Producer__r.FirstName' => 'Primary Producer First Name',
        'VRNA__Primary_Producer__r.LastName' => 'Primary Producer Last Name',
        'VRNA__Primary_Producer__r.Email' => 'Primary Producer Email',
        'VRNA__Primary_Producer__r.Phone' => 'Primary Producer Phone',
        'VRNA__Primary_Producer__r.Title' => 'Primary Producer Title',
        //'CL_Account_Manager__r.Id' => 'CL Account Manager ID',
        'CL_Account_Manager__r.Name' => 'CL Account Manager Name',
        'CL_Account_Manager__r.FirstName' => 'CL Account Manager First Name',
        'CL_Account_Manager__r.LastName' => 'CL Account Manager Last Name',
        'CL_Account_Manager__r.Email' => 'CL Account Manager Email',
        'CL_Account_Manager__r.Phone' => 'CL Account Manager Phone',
        'CL_Account_Manager__r.Title' => 'CL Account Manager Title',
        //'VRNA__Account_Manager__r.Id' => 'Account Manager ID',
        'VRNA__Account_Manager__r.Name' => 'Account Manager Name',
        'VRNA__Account_Manager__r.FirstName' => 'Account Manager First Name',
        'VRNA__Account_Manager__r.LastName' => 'Account Manager Last Name',
        'VRNA__Account_Manager__r.Email' => 'Account Manager Email',
        'VRNA__Account_Manager__r.Phone' => 'Account Manager Phone',
        'VRNA__Account_Manager__r.Title' => 'Account Manager Title',
        //'Customer_Service_Rep__r.Id' => 'CSR ID',
        'Customer_Service_Rep__r.Name' => 'CSR Name',
        'Customer_Service_Rep__r.FirstName' => 'CSR First Name',
        'Customer_Service_Rep__r.LastName' => 'CSR Last Name',
        'Customer_Service_Rep__r.Email' => 'CSR Email',
        'Customer_Service_Rep__r.Phone' => 'CSR Phone',
        'Customer_Service_Rep__r.Title' => 'CSR Title',
        //'CL_Customer_Service_Rep__r.Id' => 'CL CSR ID',
        'CL_Customer_Service_Rep__r.Name' => 'CL CSR Name',
        'CL_Customer_Service_Rep__r.FirstName' => 'CL CSR First Name',
        'CL_Customer_Service_Rep__r.LastName' => 'CL CSR Last Name',
        'CL_Customer_Service_Rep__r.Email' => 'CL CSR Email',
        'CL_Customer_Service_Rep__r.Phone' => 'CL CSR Phone',
        'CL_Customer_Service_Rep__r.Title' => 'CL CSR Title',
        'VRNA__Sub_Producer__r.Name' => 'Sub Producer Name',
        'VRNA__Sub_Producer__r.VRNA__Email__c' => 'Sub Producer Email',
        'VRNA__Sub_Producer__r.Phone' => 'Sub Producer Phone'
    };

    /**
     * @description Map of Task fields that can be included in queries
     * Key: Field API Name, Value: Field Label
     */
    public static final Map<String, String> TASK_FIELDS = new Map<String, String>{
        //'Id' => 'ID',
        'Subject' => 'Subject',
        'Description' => 'Description',
        'Status' => 'Status',
        'Priority' => 'Priority',
        'ActivityDate' => 'Due Date',
        'WhatId' => 'Related To ID',
        'WhoId' => 'Name ID',
        //'OwnerId' => 'Owner ID',
        'CreatedDate' => 'Created Date',
        'LastModifiedDate' => 'Last Modified Date',
        'IsClosed' => 'Closed',
        'IsHighPriority' => 'High Priority',
        'TaskSubtype' => 'Task Subtype',
        'Type' => 'Type'
    };

    /**
     * @description Gets the appropriate field map for a given object name
     * @param objectName The name of the object
     * @return Map<String, String> Map of field names to labels for the object
     */
    public static Map<String, String> getFieldsForObject(String objectName) {
        if (objectName == 'VRNA__Policy__c') {
            return POLICY_FIELDS;
        } else if (objectName == 'Contact') {
            return CONTACT_FIELDS;
        } else if (objectName == 'User') {
            return USER_FIELDS;
        } else if (objectName == 'Account') {
            return ACCOUNT_FIELDS;
        } else if (objectName == 'Task') {
            return TASK_FIELDS;
        } else {
            // Default fields for unknown objects
            return new Map<String, String>{
                //'Id' => 'ID',
                'Name' => 'Name',
                'CreatedDate' => 'Created Date',
                'LastModifiedDate' => 'Last Modified Date'
            };
        }
    }

    /**
     * @description Gets Policy fields (for backward compatibility)
     * @return Set<String> Set of Policy field names
     */
    public static Set<String> getSafeSystemFields() {
        return POLICY_FIELDS.keySet();
    }

    /**
     * @description Gets Policy relationship fields for use in merge templates
     * Returns all Policy fields (includes both regular and relationship fields)`q
     * @return Set<String> Set of Policy field names
     */
    public static Set<String> getPolicyRelationshipFields() {
        return getFieldsForObject('VRNA__Policy__c').keySet();
    }

    /**
     * @description Gets the field label for a given field name and object
     * @param objectName The name of the object
     * @param fieldName The API field name
     * @return String The field label, or the field name if not found
     */
    public static String getFieldLabel(String objectName, String fieldName) {
        if (objectName == 'VRNA__Policy__c' && POLICY_FIELDS.containsKey(fieldName)) {
            return POLICY_FIELDS.get(fieldName);
        } else if (objectName == 'Contact' && CONTACT_FIELDS.containsKey(fieldName)) {
            return CONTACT_FIELDS.get(fieldName);
        } else if (objectName == 'User' && USER_FIELDS.containsKey(fieldName)) {
            return USER_FIELDS.get(fieldName);
        } else if (objectName == 'Account' && ACCOUNT_FIELDS.containsKey(fieldName)) {
            return ACCOUNT_FIELDS.get(fieldName);
        }
        // Return the field name itself if no label is found
        return fieldName;
    }

    /**
     * @description Gets the field label for a given field name (defaults to Policy object)
     * @param fieldName The API field name
     * @return String The field label, or the field name if not found
     */
    public static String getFieldLabel(String fieldName) {
        return getFieldLabel('VRNA__Policy__c', fieldName);
    }

    /**
     * @description Gets the field map for a given object
     * @param objectName The name of the object
     * @return Map<String, String> Map of field names to labels
     */
    public static Map<String, String> getFieldMap(String objectName) {
        if (objectName == 'VRNA__Policy__c') {
            return POLICY_FIELDS;
        } else if (objectName == 'Contact') {
            return CONTACT_FIELDS;
        } else if (objectName == 'User') {
            return USER_FIELDS;
        } else if (objectName == 'Account') {
            return ACCOUNT_FIELDS;
        }
        return new Map<String, String>();
    }

    /**
     * @description Gets the field map for Policy object
     * @return Map<String, String> Map of field names to labels
     */
    public static Map<String, String> getPolicyFieldMap() {
        return POLICY_FIELDS;
    }

    /**
     * @description Gets the field map for Contact object
     * @return Map<String, String> Map of field names to labels
     */
    public static Map<String, String> getContactFieldMap() {
        return CONTACT_FIELDS;
    }

    /**
     * @description Gets the field map for User object
     * @return Map<String, String> Map of field names to labels
     */
    public static Map<String, String> getUserFieldMap() {
        return USER_FIELDS;
    }

    /**
     * @description Gets the field map for Account object
     * @return Map<String, String> Map of field names to labels
     */
    public static Map<String, String> getAccountFieldMap() {
        return ACCOUNT_FIELDS;
    }
}
