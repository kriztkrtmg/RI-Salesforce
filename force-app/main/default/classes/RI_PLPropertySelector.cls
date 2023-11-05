@SuppressWarnings( 'PMD.ApexSOQLInjection')
public with sharing class RI_PLPropertySelector {
    @TestVisible
    static List<VRNA__PL_Schedule__c> mockedVRNAData = new List<VRNA__PL_Schedule__c>{new VRNA__PL_Schedule__c()};
        
        static List<String> fieldList = new List<String>{
        'Id',
        'Unique_Key__c',
        'VRNA__Location_PhysicalAddress_CityName__c ',
        'VRNA__Location_PhysicalAddress_LineOne__c',
        'VRNA__Location_PhysicalAddress_PostalCode__c',
        'VRNA__Location_PhysicalAddress_StateOrProvince__c',
        'VRNA__Location_PhysicalAddress_CountyName__c',
        'VRNA__Policy__c'
         };
    public static void setFieldList(List<String> newFieldList){
        fieldList = newFieldList;
    }
    
     public static List<VRNA__PL_Schedule__c> getPropertiesForPolicy(Id policyId){
        String query = 'SELECT ' + String.join(fieldList, ',') + ' FROM VRNA__PL_Schedule__c';
        query += ' WHERE VRNA__Policy__c = \'' + policyId + '\' ORDER BY LastModifiedDate DESC';
        return queryData(query);
    }
    
     public static List<VRNA__PL_Schedule__c> getPropertiesForUniqueKey(String uniqueKey, Id policyId){
        String query = 'SELECT ' + String.join(fieldList, ',') + ' FROM VRNA__PL_Schedule__c';
        query += ' WHERE VRNA__Policy__c =\'' + policyId + '\' AND Unique_Key__c = \'' + uniqueKey +'\' ORDER BY LastModifiedDate DESC';
        return queryData(query);
    }
    static List<VRNA__PL_Schedule__c> queryData(String query){
        if(Test.isRunningTest()){
            return mockedVRNAData;
        }
        return Database.query(query);
    }
}