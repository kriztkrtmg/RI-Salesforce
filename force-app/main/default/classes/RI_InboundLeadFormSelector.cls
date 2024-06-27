@SuppressWarnings( 'PMD.ApexSOQLInjection')
public with sharing class RI_InboundLeadFormSelector {
    @TestVisible
    static List<Inbound_Lead_Form__c> mockedData;
    static List<String> fieldList = new List<String>{
            'Id',
            'Active__c',
            'Link__c',
            'Name',
            'OwnerId',
            'QR_Code__c',
            'Source__c',
            'Template__c',
            'Type__c',
            'UUID__c',
            'Partner__c',
            'Is_Marketing__c'
    };
    public static void setFieldList(List<String> newFieldList){
        fieldList = newFieldList;
    }

    public static List<Inbound_Lead_Form__c> getInboundLeadFormsFromIds( List<Id> inboundLeadFormIds){
        String query = 'SELECT ' + String.join(fieldList, ',') + ' FROM Inbound_Lead_Form__c';
        query += ' WHERE Id IN (\'' + String.join(inboundLeadFormIds, '\',\'') + '\')';
        return queryData(query);
    }

    public static List<Inbound_Lead_Form__c> getInboundLeadFormsFromUserIds( List<Id> userIds){
        String query = 'SELECT ' + String.join(fieldList, ',') + ' FROM Inbound_Lead_Form__c';
        query += ' WHERE OwnerId IN (\'' + String.join(userIds, '\',\'') + '\')';
        return queryData(query);
    }

    public static List<Inbound_Lead_Form__c> getInboundLeadFormsFromContactIds( List<Id> contactIds){
        String query = 'SELECT ' + String.join(fieldList, ',') + ' FROM Inbound_Lead_Form__c';
        query += ' WHERE Referral_Partner_Contact__c IN (\'' + String.join(contactIds, '\',\'') + '\')';
        return queryData(query);
    }

    static List<Inbound_Lead_Form__c> queryData(String query){
        if(Test.isRunningTest() && mockedData != null){
            return mockedData;
        }
        return Database.query(query);
    }
}