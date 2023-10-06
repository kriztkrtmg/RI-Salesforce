@SuppressWarnings( 'PMD.ApexSOQLInjection' )
public with sharing class QuoteRequestSelector {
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
        'Opportunity__r.Id',
        'Opportunity__r.AccountId',
        'Opportunity__r.Effective_Date__c',
        'Opportunity__r.Name',
        'Opportunity__r.Primary_Contact__c',
        'Opportunity__r.Primary_Contact__r.Id',
        'Opportunity__r.Primary_Contact__r.AccountId',
        'Opportunity__r.Primary_Contact__r.MailingStreet', 
        'Opportunity__r.Primary_Contact__r.MailingCity', 
        'Opportunity__r.Primary_Contact__r.MailingStateCode', 
        'Opportunity__r.Primary_Contact__r.MailingPostalCode',
        'Opportunity__r.Primary_Contact__r.Mailing_County__c',
        'Rating_Response__c',
        'Vehicles__c',
        'Current_Asset__c'
    };

    @AuraEnabled
    public static List<Quote_Request__c> getRequestById(Id quoteRequestId){
        String query = 'SELECT ' + String.join(fieldList, ',') + ' FROM Quote_Request__c';
        query += ' WHERE Id = \'' + quoteRequestId + '\'';
        return queryData(query);
    }

    public static List<Quote_Request__c> getRequestsForOpportunity(Id opportunityId){
        String query = 'SELECT ' + String.join(fieldList, ',') + ' FROM Quote_Request__c';
        query += ' WHERE Opportunity__c = \'' + opportunityId + '\' ORDER BY LastModifiedDate DESC';
        return queryData(query);
    }

    static List<Quote_Request__c> queryData(String query){
        if(Test.isRunningTest() && mockedData != null){
            return mockedData;
        }
        return Database.query(query);
    }
}
