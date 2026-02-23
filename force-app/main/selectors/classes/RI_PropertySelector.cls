@SuppressWarnings('PMD.ApexSOQLInjection')
public with sharing class RI_PropertySelector {
    @TestVisible
    static List<Property__c> mockedData = new List<Property__c>{ new Property__c() };

    static List<String> fieldList = new List<String>{
        'Id',
        'Name',
        'Property_Street__c',
        'Property_State__c',
        'Property_Postal_Code__c',
        'Property_Country__c',
        'Property_City__c',
        'Property_County__c',
        'Latitude_Longitude__c',
        'Account__c',
        'Purchase_Amount__c',
        'CreatedDate'
    };

    public static List<Property__c> getPropertiesForAccount(Id accountId) {
        String query = 'SELECT ' + String.join(fieldList, ',') + ' FROM Property__c';
        query += ' WHERE Account__c = \'' + accountId + '\' ORDER BY LastModifiedDate DESC';
        return queryData(query);
    }

    public static List<Property__c> getPropertyByIds(List<Id> propertyIds) {
        String query = 'SELECT ' + String.join(fieldList, ',') + ' FROM Property__c';
        query += ' WHERE Id IN (\'' + String.join(propertyIds, '\',\'') + '\')';
        return queryData(query);
    }

    public static List<Property__c> getPropertiesForUniqueKey(String uniqueKey, Id accountId) {
        String query = 'SELECT ' + String.join(fieldList, ',') + ' FROM Property__c';
        query +=
            ' WHERE Account__c =\'' +
            accountId +
            '\' AND Unique_Key__c = \'' +
            uniqueKey +
            '\' ORDER BY LastModifiedDate DESC';
        return queryData(query);
    }

    static List<Property__c> queryData(String query) {
        if (Test.isRunningTest() && mockedData != null) {
            return mockedData;
        }
        return Database.query(query);
    }
}
