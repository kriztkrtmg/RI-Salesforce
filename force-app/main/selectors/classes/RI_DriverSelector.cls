@SuppressWarnings( 'PMD.ApexSOQLInjection')
public with sharing class RI_DriverSelector {
    @TestVisible
    static List<Driver__c> mockedData;
    static Set<String> fieldList = new Set<String>{
        'Id',
        'Accident_Past_Five_Years__c',
        'Date_of_Birth__c',
        'Date_First_Licensed__c',
        'Defensive_Driver__c',
        //'Driver_Insured_Type__c',
        'Driver_License__c',
        //'Driver_License_Type__c',
        //'Driver_Number__c',
        'Education_Level__c',
        'Financial_Responsibility__c',
        'Name',
        'First_Name__c',
        'Middle_Name__c',
        'Gender__c',
        'Good_Driver__c',
        'Last_Name__c',
        'License_Status__c',
        'Marital_Status__c',
        'Mature_Driver__c',
        'Primary_Driver__c',
        'Relationship_To__c',
        'Residence_Status__c',
        'Residence_Type__c',
        'State__c',
        //'Suspended_Three_Years__c',
        'Unique_Key__c',
        'Account__c',
        'CreatedDate',
        'Lookup_Source__c'
    };


    public static void setFieldList(Set<String> newFieldList){
        fieldList = newFieldList;
    }

    public static List<Driver__c> getDriverById(List<String> sfFields, Id driverId){
        if(sfFields != null && !sfFields.isEmpty()) {
            fieldList.addAll(sfFields);
        }
        String query = 'SELECT ' + String.join((Iterable<String>)fieldList, ',') + ' FROM Driver__c';
        query += ' WHERE Id = \'' + driverId + '\'';
        return queryData(query);
    }

    public static List<Driver__c> getDriversForAccount(List<String> sfFields, Id accountId){
        if(sfFields != null && !sfFields.isEmpty()) {
            fieldList.addAll(sfFields);
        }
        String query = 'SELECT ' + String.join((Iterable<String>)fieldList, ',') + ' FROM Driver__c';
        query += ' WHERE Account__c = \'' + accountId + '\'';
        return queryData(query);
    }

    static List<Driver__c> queryData(String query){
        if(Test.isRunningTest() && mockedData != null){
            return mockedData;
        }
        return Database.query(query);
    }
}