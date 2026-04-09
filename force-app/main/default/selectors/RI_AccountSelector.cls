/**
 * @description       : Helper calss for Accounts
 * @author            : Binod
 * @last modified on  : 04-04-2025
 **/
@SuppressWarnings('PMD.ApexSOQLInjection')
public without sharing class RI_AccountSelector {
    @TestVisible
    static List<Account> mockedData;
    static List<String> fieldList = new List<String>{
        'Id',
        'Name',
        'VRNA__First_Name__c',
        'VRNA__Last_Name__c',
        'VRNA__Email__c',
        'VRNA__Birthdate__c',
        'Inbound_Lead_Form__c',
        'Phone',
        'OwnerId',
        'RecordTypeId',
        'Agency__c',
        'Branch__c',
        'ShippingStreet',
        'ShippingCity',
        'ShippingState',
        'ShippingStateCode',
        'ShippingPostalCode',
        'ShippingCountry',
        'ShippingCountryCode',
        'BillingStreet',
        'BillingCity',
        'BillingState',
        'BillingPostalCode',
        'Owner.Email',
        'Owner.Phone',
        'Owner.Name',
        'VRNA__Primary_Producer__r.Name',
        'VRNA__Primary_Producer__r.Email',
        'VRNA__Primary_Producer__r.Phone',
        'VRNA__Account_Manager__r.Name',
        'VRNA__Account_Manager__r.Email',
        'VRNA__Account_Manager__r.Phone',
        'Record_Type_Initial__c',
        'Customer_Service_Rep__c',
        'VRNA__Primary_Producer__c',
        'VRNA__Account_Manager__c',
        'VRNA__Total_In_Force_CL_Policies__c',
        'VRNA__Total_In_Force_PL_Policies__c',
        'VRAS__Payment_Preference__c',
        'VRNA__Referral_Source__c',
        'Business_NAICS_Code__c',
        'Business_NAICS_Code__r.NAICS_Code__c',
        'Business_NAICS_Code__r.NAICS_Description__c',
        'Business_NAICS_Code__r.Industry_Title__c',
        'Branch_Phones__c',
        'Customer_Status__c'
    };

    /**
     * @description Fetches the Accounts associated with a given Inbound Lead Form ID.
     * @param inboundLeadFormIds The ID of the Inbound Lead Form.
     * @return A list of Account records.
     */
    public static List<Account> getAccountsByInboundLeadFormIds(List<Id> inboundLeadFormIds) {
        String query = 'SELECT ' + String.join(fieldList, ',') + ' FROM Account';
        query += ' WHERE Inbound_Lead_Form__c IN (\'' + String.join(inboundLeadFormIds, '\',\'') + '\')';
        return queryData(query);
    }

    /**
     * @description Fetches the Accounts associated with a given Account ID.
     * @param accountIds The ID of the Account.
     * @return A list of Account records.
     */
    public static List<Account> getAccountsByAccountIds(List<Id> accountIds) {
        String query = 'SELECT ' + String.join(fieldList, ',') + ' FROM Account';
        query += ' WHERE Id IN (\'' + String.join(accountIds, '\',\'') + '\')';
        return queryData(query);
    }

    /**
     * @description Fetches the Accounts associated with a given Email Address.
     * @param emails The Email Address.
     * @return A list of Account records.
     */
    public static List<Account> getAccountByEmailAddress(List<String> emails) {
        if (emails == null || emails.isEmpty()) {
            return new List<Account>();
        }

        String query = 'SELECT ' + String.join(fieldList, ',') + ' FROM Account ' + 'WHERE VRNA__Email__c IN :emails ';

        return Database.query(query);
    }

    /**
     * @description Fetches the Account associated with a given Policy ID.
     * @param policyId The ID of the VRNA__Policy__c record.
     * @return A list of Account records (should be size 0 or 1).
     */
    public static List<Account> getAccountByPolicyId(Id policyId) {
        if (Schema.sObjectType.Account.isAccessible() && Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
            Id accountId = [
                SELECT VRNA__Account__c
                FROM VRNA__Policy__c
                WHERE Id = :policyId
                LIMIT 1
            ]
            .VRNA__Account__c;

            // Build and run the dynamic SOQL
            String query = 'SELECT ' + String.join(fieldList, ',') + ' FROM Account WHERE Id = :accountId';
            return Database.query(query);
        }
        return null;
    }

    static List<Account> queryData(String query) {
        if (Test.isRunningTest() && mockedData != null) {
            return mockedData;
        }
        return Database.query(query);
    }
}
