@SuppressWarnings( 'PMD.ApexSOQLInjection')
public with sharing class RI_ContactSelector {
    @TestVisible
    static List<Contact> mockedData;
    static List<String> fieldList = new List<String>{
        'Id',
        'AccountId',
        'Account.Id',
        'Account.Name',
        'FirstName',
        'LastName',
        'Email',
        'Name',
        'Phone'
        };
    public static void setFieldList(List<String> newFieldList){
        fieldList = newFieldList;
    }

    public static List<Contact> getContactsByUserIds( List<Id> userIds){
        String query = 'SELECT ' + String.join(fieldList, ',') + ' FROM Contact';
        query += ' WHERE Related_User_Id__c IN (\'' + String.join(userIds, '\',\'') + '\')';
        return queryData(query);
    }

    public static List<Contact> getContactsByContactIds( List<Id> contactIds){
        String query = 'SELECT ' + String.join(fieldList, ',') + ' FROM Contact';
        query += ' WHERE Id IN (\'' + String.join(contactIds, '\',\'') + '\')';
        return queryData(query);
    }

    public static List<Contact> getContactsByAccountIds( List<Id> accountIds){
        String query = 'SELECT ' + String.join(fieldList, ',') + ' FROM Contact';
        query += ' WHERE AccountId IN (\'' + String.join(accountIds, '\',\'') + '\')';
        return queryData(query);
    }

    public static Contact getContactWithFields(String[] fields, String contactId) {
        String query = 'SELECT ' + String.join(fields, ',') + ' FROM Contact WHERE Id = \'' + contactId + '\' LIMIT 1';
        return queryData(query).get(0);
    }

    static List<Contact> queryData(String query){
        if(Test.isRunningTest() && mockedData != null){
            return mockedData;
        }
        return Database.query(query);
    }
}