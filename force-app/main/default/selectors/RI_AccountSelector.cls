@SuppressWarnings( 'PMD.ApexSOQLInjection')
public with sharing class RI_AccountSelector {
    @TestVisible
    static List<Account> mockedData;
    static List<String> fieldList = new List<String>{
            'Id',
            'Name',
            'Inbound_Lead_Form__c',
            'Phone',
            'OwnerId',
            'RecordTypeId'
    };

    public static List<Account> getAccountsByInboundLeadFormIds(List<Id> inboundLeadFormIds) {
        String query = 'SELECT ' + String.join(fieldList, ',') + ' FROM Account';
        query += ' WHERE Inbound_Lead_Form__c IN (\'' + String.join(inboundLeadFormIds, '\',\'') + '\')';
        return queryData(query);
    }

    public static List<Account> getAccountsByAccountIds(List<Id> accountIds) {
        String query = 'SELECT ' + String.join(fieldList, ',') + ' FROM Account';
        query += ' WHERE Id IN (\'' + String.join(accountIds, '\',\'') + '\')';
        return queryData(query);
    }

    static List<Account> queryData(String query){
        if(Test.isRunningTest() && mockedData != null){
            return mockedData;
        }
        return Database.query(query);
    }
}