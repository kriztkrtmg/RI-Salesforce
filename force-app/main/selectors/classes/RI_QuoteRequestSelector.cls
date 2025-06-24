@SuppressWarnings('PMD.ApexSOQLInjection')
public with sharing class RI_QuoteRequestSelector {
    @TestVisible
    static List<Quote_Request__c> mockedData;
    static List<String> fieldList = new List<String>{
        'Id',
        'JSON_Payload__c',
        'Transaction_Id__c',
        'Carrier_Codes__c',
        'Quick_Quote__c',
        'Drivers__c',
        'Line_of_Business_Type__c',
        'Last_Stage__c',
        'LastModifiedDate',
        'Status__c',
        'Property__c',
        'Property__r.Property_Street__c',
        'Property__r.Property_State__c',
        'Policy__r.Id',
        'Policy__r.VRNA__Account__c',
        'Policy__r.VRNA__Effective_Date__c',
        'Policy__r.Name',
        'Policy__r.Primary_Contact__c',
        'Policy__r.Primary_Contact__r.Id',
        'Policy__r.Primary_Contact__r.AccountId',
        'Policy__r.Primary_Contact__r.MailingStreet',
        'Policy__r.Primary_Contact__r.MailingCity',
        'Policy__r.Primary_Contact__r.MailingStateCode',
        'Policy__r.Primary_Contact__r.MailingPostalCode',
        'Policy__r.VRNA__Policy_Type__c',
        'Rating_Response__c',
        'Vehicles__c',
        'Current_Asset__c',
        'Is_Cloned__c',
        'Is_coverage_prefilled__c'
    };

    @AuraEnabled
    public static List<Quote_Request__c> getRequestById(Id quoteRequestId) {
        String query = 'SELECT ' + String.join(fieldList, ',') + ' FROM Quote_Request__c';
        query += ' WHERE Id = \'' + quoteRequestId + '\'';
        return queryData(query);
    }

    public static List<Quote_Request__c> getRequestsForPolicy(Id policyId) {
        String query = 'SELECT ' + String.join(fieldList, ',') + ' FROM Quote_Request__c';
        query += ' WHERE Policy__c = \'' + policyId + '\' ORDER BY LastModifiedDate DESC';
        return queryData(query);
    }

    static List<Quote_Request__c> queryData(String query) {
        if (Test.isRunningTest() && mockedData != null) {
            return mockedData;
        }
        return Database.query(query);
    }
}
