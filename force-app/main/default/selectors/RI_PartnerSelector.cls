@SuppressWarnings('PMD.ApexSOQLInjection')
public with sharing class RI_PartnerSelector {
    @TestVisible
    static List<Partner__c> mockedData;

    static List<String> fieldList = new List<String>{
        'Id',
        'Name',
        'Email__c',
        'Company__c',
        'Company__r.Id',
        'Company__r.Name'
    };

    public static void setFieldList(List<String> newFieldList){
        fieldList = newFieldList;
    }

    public static List<Partner__c> getPartnersByPartnerIds( List<Id> partnerIds) {
        String query = 'SELECT ' + String.join(fieldList, ', ') + ' FROM Partner__c';
        query += ' WHERE Id IN (\'' + String.join(partnerIds, '\',\'') + '\')';
        return queryData(query);
    }

    static List<Partner__c> queryData(String query){
        if(Test.isRunningTest() && mockedData != null){
            return mockedData;
        }
        return Database.query(query);
    }
}