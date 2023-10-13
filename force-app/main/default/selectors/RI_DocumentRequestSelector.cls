@SuppressWarnings( 'PMD.ApexSOQLInjection')
public with sharing class RI_DocumentRequestSelector {
    @TestVisible
    static List<Document_Request__c> mockedData;

    static List<String> fieldList = new List<String> {
        'Id',
        'Name',
        'OwnerId',
        'Document_Types__c',
        'Document_Request_Link__c',
        'Errors__c',
        'Policy__c',
        'Other_Documents__c',
        'Product_Type__c',
        'Status__c',
        'Type__c'
    };

    public static void setFieldList(List<String> newFieldList){
        fieldList = newFieldList;
    }
    
    public static List<Document_Request__c> getDocumentRequestByIds(Set<Id> documentRequestIds){
        String query = 'SELECT ' + String.join(fieldList, ',') + ' FROM Document_Request__c';
        query += ' WHERE Id IN (\'' + String.join(documentRequestIds, '\',\'') + '\')';
        return queryData(query);
    }

    static List<Document_Request__c> queryData(String query){
        if(Test.isRunningTest() && mockedData != null){
            return mockedData;
        }
        return Database.query(query);
    }

}