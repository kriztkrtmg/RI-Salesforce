@SuppressWarnings( 'PMD.ApexSOQLInjection')
public with sharing class RI_InboundLeadFormBrandingSelector {
    @TestVisible
    static List<Inbound_Lead_Form_Branding__c> mockedData;
    static List<String> fieldList = new List<String>{
            'Id',
            'Profile_Image__c',
            'User__c',
            'Display_Name__c'
    };

    public static void setFieldList(List<String> newFieldList){
        fieldList = newFieldList;
    }

    public static Map<Id, Inbound_Lead_Form_Branding__c> getInboundLeadFormBrandingForUsers(List<Id> userIds) {
        Map<Id, Inbound_Lead_Form_Branding__c> brandingMap = new Map<Id, Inbound_Lead_Form_Branding__c>();
    
        String query = 'SELECT ' + String.join(fieldList, ',') + ' FROM Inbound_Lead_Form_Branding__c';
        query += ' WHERE User__c IN (\'' + String.join(userIds, '\',\'') + '\')';
    
        List<Inbound_Lead_Form_Branding__c> brandingList = queryData(query);
    
        for (Inbound_Lead_Form_Branding__c branding : brandingList) {
            brandingMap.put(branding.User__c, branding);
        }
    
        return brandingMap;
    }

    static List<Inbound_Lead_Form_Branding__c> queryData(String query){
        if(Test.isRunningTest() && mockedData != null){
            return mockedData;
        }
        return Database.query(query);
    }
}