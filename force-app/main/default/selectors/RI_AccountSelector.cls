@SuppressWarnings( 'PMD.ApexSOQLInjection')
public with sharing class RI_AccountSelector {
    @TestVisible
    static List<Account> mockedData;
    static List<String> fieldList = new List<String>{
            'Id',
            'Name',
            'VRNA__First_Name__c',
            'VRNA__Last_Name__c',
            'VRNA__Email__c',
            'Inbound_Lead_Form__c',
            'Phone',
            'OwnerId',
            'RecordTypeId',
            'Agency__c',
            'Branch__c'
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

    public static List<Account> getEmployeeAccountByResidentStateForWebsiteLead(String stateCode) {
        String query = 'SELECT Id, VRNA__Producers_User_Record__c from Account';
        query += ' WHERE RecordType.DeveloperName=\'Employee\' AND Website_Lead_Assignment__c=true AND Resident_State__c=\'' + stateCode + '\' LIMIT 1';
        return queryData(query);
    }

    static List<Account> queryData(String query){
        if(Test.isRunningTest() && mockedData != null){
            return mockedData;
        }
        return Database.query(query);
    }
}