@SuppressWarnings( 'PMD.ApexSOQLInjection')
public with sharing class RI_PLDriverSelector {
    @TestVisible
    static List<VRNA__PL_Schedule__c> mockedData;
    static Set<String> fieldList = new Set<String>{
        'Id',
        'Name',
        'Driver_FullName__c',
        'Unique_Key__c',
        'VRNA__Driver_LicensedDate__c',
        'VRNA__Driver_BirthDate__c',
        'VRNA__Driver_GivenName__c',
        'VRNA__Driver_GenderCode__c',
        'VRNA__Driver_GoodDriverIndicator__c',
        'VRNA__Driver_Surname__c',
        'VRNA__Driver_LicenseNumberIdentifier__c',
        'VRNA__Driver_MatureDriverIndicator__c',
        'VRNA__Driver_OtherGivenNameInitial__c',
        'VRNA__Driver_Occupation__c',
        'VRNA__Driver_LicensedStateOrProvinceCode__c'

    };


    public static void setFieldList(Set<String> newFieldList){
        fieldList = newFieldList;
    }

    public static List<VRNA__PL_Schedule__c> getDriverById(List<String> sfFields, Id driverId){
        if(sfFields != null && !sfFields.isEmpty()) {
            fieldList.addAll(sfFields);
        }
        String query = 'SELECT ' + String.join((Iterable<String>)fieldList, ',') + ' FROM VRNA__PL_Schedule__c';
        query += ' WHERE Id = \'' + driverId + '\'';
        return queryData(query);
    }

    public static List<VRNA__PL_Schedule__c> getDriversForPolicy(List<String> sfFields, Id policyId){
        if(sfFields != null && !sfFields.isEmpty()) {
            fieldList.addAll(sfFields);
        }
        String query = 'SELECT ' + String.join((Iterable<String>)fieldList, ',') + ' FROM VRNA__PL_Schedule__c';
        query += ' WHERE VRNA__Policy__c = \'' + policyId + '\'';
        return queryData(query);
    }

    static List<VRNA__PL_Schedule__c> queryData(String query){
        if(Test.isRunningTest() && mockedData != null){
            return mockedData;
        }
        return Database.query(query);
    }
}