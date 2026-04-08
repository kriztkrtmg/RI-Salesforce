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
        'VRNA__Account__r.BillingCity' => 'Account Billing City',
        'VRNA__Account__r.BillingCountry' => 'Account Billing Country',
        'VRNA__Account__r.BillingPostalCode' => 'Account Billing Postal Code',
        'VRNA__Account__r.BillingState' => 'Account Billing State',
        'VRNA__Account__r.BillingStreet' => 'Account Billing Street',
        'VRNA__Account__r.VRNA__Email__c' => 'Account Email',
        'VRNA__Account__r.VRNA__First_Name__c' => 'Account First Name',
        'VRNA__Account__c' => 'Account ID',
        'VRNA__Account__r.VRNA__Last_Name__c' => 'Account Last Name',
        'VRNA__Account__r.Name' => 'Account Name',
        'VRNA__Account__r.Phone' => 'Account Phone',
        'VRNA__Account_Manager__r.Email' => 'Account Manager Email',
        'VRNA__Account_Manager__r.FirstName' => 'Account Manager First Name',
        'VRNA__Account_Manager__c' => 'Account Manager ID',
        'VRNA__Account_Manager__r.LastName' => 'Account Manager Last Name',
        'VRNA__Account_Manager__r.Name' => 'Account Manager Name',
        'VRNA__Account_Manager__r.Phone' => 'Account Manager Phone',
        'VRNA__Account_Manager__r.Title' => 'Account Manager Salutation',
        'VRNA__Agency_Code__c' => 'Agency Code',
        'VRNA__Annualized_Premium__c' => 'Annualized Premium',
        'VRNA__Billing_Company__r.Name' => 'Billing Company Name',
        'VRNA__Billing_Type__c' => 'Billing Type',
        'VRNA__Branch__c' => 'Branch',
        'VRNA__Cancellation_Date__c' => 'Cancellation Date',
        'Customer_Service_Representative__r.Email' => 'CSR Email',
        'Customer_Service_Representative__r.FirstName' => 'CSR First Name',
        'Customer_Service_Representative__c' => 'CSR ID',
        'Customer_Service_Representative__r.LastName' => 'CSR Last Name',
        'Customer_Service_Representative__r.Name' => 'CSR Name',
        'Customer_Service_Representative__r.Phone' => 'CSR Phone',
        'Customer_Service_Representative__r.Title' => 'CSR Salutation',
        'Date_Bound__c' => 'Date Bound',
        'VRNA__Department__c' => 'Department',
        'VRNA__Effective_Date__c' => 'Effective Date',
        'VRNA__Expiration_Date__c' => 'Expiration Date',
        'VRNA__House__c' => 'House',
        'Id' => 'ID',
        'VRNA__Initial_Premium_Amount__c' => 'Initial Premium Amount',
        'VRNA__Issuing_Carrier__r.Name' => 'Issuing Carrier',
        'VRNA__Issuing_Carrier__c' => 'Issuing Carrier ID',
        'OwnerId' => 'Owner ID',
        'VRNA__Billing_Company__r.Insured_Short_Payment_Link__c' => 'Payment Link',
        'Payment_Type__c' => 'Payment Type',
        'VRNA__Policy_Issuing_State_picklist__c' => 'Policy Issuing State',
        'Name' => 'Policy Name',
        'VRNA__Policy_Number__c' => 'Policy Number',
        'VRNA__Policy_Type__c' => 'Policy Type',
        'VRNA__Primary_Producer__r.Email' => 'Primary Producer Email',
        'VRNA__Primary_Producer__r.FirstName' => 'Primary Producer First Name',
        'VRNA__Primary_Producer__c' => 'Primary Producer ID',
        'VRNA__Primary_Producer__r.LastName' => 'Primary Producer Last Name',
        'VRNA__Primary_Producer__r.Name' => 'Primary Producer Name',
        'VRNA__Primary_Producer__r.Phone' => 'Primary Producer Phone',
        'VRNA__Primary_Producer__r.Title' => 'Primary Producer Salutation',
        'VRNA__Prior_Expired_Policy__r.Name' => 'Prior Expired Policy',
        'VRNA__Prior_Expired_Policy__r.VRNA__Agency_Code__c' => 'Prior Expired Policy Agency Code',
        'VRNA__Prior_Expired_Policy__r.VRNA__Annualized_Premium__c' => 'Prior Expired Policy Annualized Premium',
        'VRNA__Prior_Expired_Policy__r.VRNA__Billing_Company__r.Name' => 'Prior Expired Policy Billing Company',
        'VRNA__Prior_Expired_Policy__r.VRNA__Billing_Type__c' => 'Prior Expired Policy Billing Type',
        'VRNA__Prior_Expired_Policy__r.VRNA__Branch__c' => 'Prior Expired Policy Branch',
        'VRNA__Prior_Expired_Policy__r.VRNA__Department__c' => 'Prior Expired Policy Department',
        'VRNA__Prior_Expired_Policy__r.VRNA__Effective_Date__c' => 'Prior Expired Policy Effective Date',
        'VRNA__Prior_Expired_Policy__r.VRNA__Expiration_Date__c' => 'Prior Expired Policy Expiration Date',
        'VRNA__Prior_Expired_Policy__r.VRNA__Initial_Premium_Amount__c' => 'Prior Expired Policy Initial Premium Amount',
        'VRNA__Prior_Expired_Policy__r.VRNA__Issuing_Carrier__r.Name' => 'Prior Expired Policy Issuing Carrier',
        'VRNA__Prior_Expired_Policy__r.VRNA__Policy_Issuing_State_picklist__c' => 'Prior Expired Policy Issuing State',
        'VRNA__Prior_Expired_Policy__r.VRNA__Policy_Number__c' => 'Prior Expired Policy Number',
        'VRNA__Prior_Expired_Policy__r.Payment_Type__c' => 'Prior Expired Policy Payment Type',
        'VRNA__Prior_Expired_Policy__r.Risk_Address__City__s' => 'Prior Expired Policy Risk Address City',
        'VRNA__Prior_Expired_Policy__r.Risk_Address__PostalCode__s' => 'Prior Expired Policy Risk Address Postal Code',
        'VRNA__Prior_Expired_Policy__r.Risk_Address__StateCode__s' => 'Prior Expired Policy Risk Address State Code',
        'VRNA__Prior_Expired_Policy__r.Risk_Address__Street__s' => 'Prior Expired Policy Risk Address Street',
        'VRNA__Prior_Expired_Policy__r.VRNA__Status__c' => 'Prior Expired Policy Status',
        'Remarketing_Specialist__r.Email' => 'Remarketing Specialist Email',
        'Remarketing_Specialist__r.Name' => 'Remarketing Specialist Name',
        'Remarketing_Specialist__r.Phone' => 'Remarketing Specialist Phone',
        'Risk_Address__City__s' => 'Risk Address City',
        'Risk_Address__PostalCode__s' => 'Risk Address Postal Code',
        'Risk_Address__StateCode__s' => 'Risk Address State Code',
        'Risk_Address__Street__s' => 'Risk Address Street',
        'VRNA__Status__c' => 'Status',
        'VRNA__Sub_Producer__r.VRNA__Email__c' => 'Sub Producer Email',
        'VRNA__Sub_Producer__r.Name' => 'Sub Producer Name',
        'VRNA__Sub_Producer__r.Phone' => 'Sub Producer Phone',
        'VRNA__Superseded_By__r.Name' => 'Superseded By',
        'VRNA__Superseded_By__r.VRNA__Agency_Code__c' => 'Superseded By Agency Code',
        'VRNA__Superseded_By__r.VRNA__Annualized_Premium__c' => 'Superseded By Annualized Premium',
        'VRNA__Superseded_By__r.VRNA__Billing_Company__r.Name' => 'Superseded By Billing Company',
        'VRNA__Superseded_By__r.VRNA__Billing_Type__c' => 'Superseded By Billing Type',
        'VRNA__Superseded_By__r.VRNA__Branch__c' => 'Superseded By Branch',
        'VRNA__Superseded_By__r.VRNA__Department__c' => 'Superseded By Department',
        'VRNA__Superseded_By__r.VRNA__Effective_Date__c' => 'Superseded By Effective Date',
        'VRNA__Superseded_By__r.VRNA__Expiration_Date__c' => 'Superseded By Expiration Date',
        'VRNA__Superseded_By__r.VRNA__Initial_Premium_Amount__c' => 'Superseded By Initial Premium Amount',
        'VRNA__Superseded_By__r.VRNA__Issuing_Carrier__r.Name' => 'Superseded By Issuing Carrier',
        'VRNA__Superseded_By__r.VRNA__Policy_Issuing_State_picklist__c' => 'Superseded By Issuing State',
        'VRNA__Superseded_By__r.VRNA__Policy_Number__c' => 'Superseded By Policy Number',
        'VRNA__Superseded_By__r.Payment_Type__c' => 'Superseded By Payment Type',
        'VRNA__Superseded_By__r.Risk_Address__City__s' => 'Superseded By Risk Address City',
        'VRNA__Superseded_By__r.Risk_Address__PostalCode__s' => 'Superseded By Risk Address Postal Code',
        'VRNA__Superseded_By__r.Risk_Address__StateCode__s' => 'Superseded By Risk Address State Code',
        'VRNA__Superseded_By__r.Risk_Address__Street__s' => 'Superseded By Risk Address Street',
        'VRNA__Superseded_By__r.VRNA__Status__c' => 'Superseded By Status'
    };

    /**
     * @description Map of Policy Change (Change Request Endorsement) fields for automation queries.
     * Communication uses the related Policy; only Id and VRNA__Policy__c are required for resolution.
     */
    public static final Map<String, String> CHANGE_REQUEST_ENDORSEMENT_FIELDS = new Map<String, String>{
        'Id' => 'ID',
        'VRNA__Policy__c' => 'Policy ID',
        'Name' => 'Name',
        'CreatedDate' => 'Created Date',
        'VRNA__Status__c' => 'Status',
        'VRNA__Type__c' => 'Type',
        'VRNA__Endorsement_Effective_Date__c' => 'Endorsement Effective Date'
    };

    /**
     * @description Map of Contact fields that can be included in queries
     * Key: Field API Name, Value: Field Label
     */
    public static final Map<String, String> CONTACT_FIELDS = new Map<String, String>{
        'AccountId' => 'Account ID',
        'Birthdate' => 'Birthdate',
        'Email' => 'Email',
        'Fax' => 'Fax',
        'FirstName' => 'First Name',
        'Name' => 'Full Name',
        'HomePhone' => 'Home Phone',
        'Id' => 'ID',
        'LastName' => 'Last Name',
        'MailingCity' => 'Mailing City',
        'MailingCountry' => 'Mailing Country',
        'MailingPostalCode' => 'Mailing Postal Code',
        'MailingState' => 'Mailing State',
        'MailingStreet' => 'Mailing Street',
        'MobilePhone' => 'Mobile Phone',
        'OtherPhone' => 'Other Phone',
        'Phone' => 'Phone',
        'Title' => 'Salutation'
    };

    /**
     * @description Map of User fields that can be included in queries
     * Key: Field API Name, Value: Field Label
     */
    public static final Map<String, String> USER_FIELDS = new Map<String, String>{
        'Email' => 'Email',
        'FirstName' => 'First Name',
        'Name' => 'Full Name',
        'Id' => 'ID',
        'LastName' => 'Last Name',
        'MobilePhone' => 'Mobile Phone',
        'Phone' => 'Phone',
        'Title' => 'Salutation'
    };

    /**
     * @description Map of Account fields that can be included in queries
     * Key: Field API Name, Value: Field Label
     */
    public static final Map<String, String> ACCOUNT_FIELDS = new Map<String, String>{
        'Name' => 'Account Name',
        'Type' => 'Account Type',
        'VRNA__Account_Manager__r.Email' => 'Account Manager Email',
        'VRNA__Account_Manager__r.FirstName' => 'Account Manager First Name',
        'VRNA__Account_Manager__c' => 'Account Manager ID',
        'VRNA__Account_Manager__r.LastName' => 'Account Manager Last Name',
        'VRNA__Account_Manager__r.Name' => 'Account Manager Name',
        'VRNA__Account_Manager__r.Phone' => 'Account Manager Phone',
        'VRNA__Account_Manager__r.Title' => 'Account Manager Salutation',
        'BillingCity' => 'Billing City',
        'BillingCountry' => 'Billing Country',
        'BillingPostalCode' => 'Billing Postal Code',
        'BillingState' => 'Billing State',
        'BillingStreet' => 'Billing Street',
        'CL_Account_Manager__r.Email' => 'CL Account Manager Email',
        'CL_Account_Manager__r.FirstName' => 'CL Account Manager First Name',
        'CL_Account_Manager__c' => 'CL Account Manager ID',
        'CL_Account_Manager__r.LastName' => 'CL Account Manager Last Name',
        'CL_Account_Manager__r.Name' => 'CL Account Manager Name',
        'CL_Account_Manager__r.Phone' => 'CL Account Manager Phone',
        'CL_Account_Manager__r.Title' => 'CL Account Manager Salutation',
        'CL_Customer_Service_Rep__r.Email' => 'CL CSR Email',
        'CL_Customer_Service_Rep__r.FirstName' => 'CL CSR First Name',
        'CL_Customer_Service_Rep__c' => 'CL CSR ID',
        'CL_Customer_Service_Rep__r.LastName' => 'CL CSR Last Name',
        'CL_Customer_Service_Rep__r.Name' => 'CL CSR Name',
        'CL_Customer_Service_Rep__r.Phone' => 'CL CSR Phone',
        'CL_Customer_Service_Rep__r.Title' => 'CL CSR Salutation',
        'CreatedDate' => 'Created Date',
        'Customer_Service_Rep__r.Email' => 'CSR Email',
        'Customer_Service_Rep__r.FirstName' => 'CSR First Name',
        'Customer_Service_Rep__c' => 'CSR ID',
        'Customer_Service_Rep__r.LastName' => 'CSR Last Name',
        'Customer_Service_Rep__r.Name' => 'CSR Name',
        'Customer_Service_Rep__r.Phone' => 'CSR Phone',
        'Customer_Service_Rep__r.Title' => 'CSR Salutation',
        'VRNA__Email__c' => 'Email',
        'Field_Marketing_Representative__c' => 'Field Marketing Representative',
        'VRNA__First_Name__c' => 'First Name',
        'Industry' => 'Industry',
        'Insured_Short_Payment_Link__c' => 'Insured Short Payment Link',
        'VRNA__Last_Name__c' => 'Last Name',
        'Owner.Name' => 'Owner Name',
        'OwnerId' => 'Owner ID',
        'Phone' => 'Phone',
        'VRNA__Primary_EB_Producer__c' => 'Primary EB Producer',
        'VRNA__Primary_Producer__r.Email' => 'Primary Producer Email',
        'VRNA__Primary_Producer__r.FirstName' => 'Primary Producer First Name',
        'VRNA__Primary_Producer__c' => 'Primary Producer ID',
        'VRNA__Primary_Producer__r.LastName' => 'Primary Producer Last Name',
        'VRNA__Primary_Producer__r.Name' => 'Primary Producer Name',
        'VRNA__Primary_Producer__r.Phone' => 'Primary Producer Phone',
        'VRNA__Primary_Producer__r.Title' => 'Primary Producer Salutation',
        'ShippingCity' => 'Shipping City',
        'ShippingCountry' => 'Shipping Country',
        'ShippingPostalCode' => 'Shipping Postal Code',
        'ShippingState' => 'Shipping State',
        'ShippingStreet' => 'Shipping Street',
        'VRNA__Sub_Producer__r.VRNA__Email__c' => 'Sub Producer Email',
        'VRNA__Sub_Producer__r.Name' => 'Sub Producer Name',
        'VRNA__Sub_Producer__r.Phone' => 'Sub Producer Phone',
        'Trucking_Account_Manager__r.Email' => 'Trucking Account Manager Email',
        'Trucking_Account_Manager__r.FirstName' => 'Trucking Account Manager First Name',
        'Trucking_Account_Manager__c' => 'Trucking Account Manager ID',
        'Trucking_Account_Manager__r.LastName' => 'Trucking Account Manager Last Name',
        'Trucking_Account_Manager__r.Name' => 'Trucking Account Manager Name',
        'Trucking_Account_Manager__r.Phone' => 'Trucking Account Manager Phone',
        'Trucking_Account_Manager__r.Title' => 'Trucking Account Manager Salutation',
        'Trucking_Customer_Service_Rep__r.Email' => 'Trucking CSR Email',
        'Trucking_Customer_Service_Rep__r.FirstName' => 'Trucking CSR First Name',
        'Trucking_Customer_Service_Rep__c' => 'Trucking CSR ID',
        'Trucking_Customer_Service_Rep__r.LastName' => 'Trucking CSR Last Name',
        'Trucking_Customer_Service_Rep__r.Name' => 'Trucking CSR Name',
        'Trucking_Customer_Service_Rep__r.Phone' => 'Trucking CSR Phone',
        'Trucking_Customer_Service_Rep__r.Title' => 'Trucking CSR Salutation',
        'Website' => 'Website'
    };

    /**
     * @description Map of Task fields that can be included in queries
     * Key: Field API Name, Value: Field Label
     */
    public static final Map<String, String> TASK_FIELDS = new Map<String, String>{
        'IsClosed' => 'Closed',
        'CreatedDate' => 'Created Date',
        'Description' => 'Description',
        'ActivityDate' => 'Due Date',
        'IsHighPriority' => 'High Priority',
        'LastModifiedDate' => 'Last Modified Date',
        'WhoId' => 'Name ID',
        'Priority' => 'Priority',
        'WhatId' => 'Related To ID',
        'Status' => 'Status',
        'Subject' => 'Subject',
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
        } else if (objectName == 'VRNA__Change_Request_Endorsement__c') {
            return CHANGE_REQUEST_ENDORSEMENT_FIELDS;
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
}
