@SuppressWarnings( 'PMD.ApexSOQLInjection')
public with sharing class RI_PLVehicleSelector {
    @TestVisible
    static List<VRNA__PL_Vehicle__c> mockedData;
    static Set<String> fieldList = new Set<String>{
        'Id',
        'Unique_Key__c',
        'VRNA__Policy__r.VRNA__Account__c',
        'VRNA__Vehicle_AnnualMileCount__c',
        'VRNA__Vehicle_ManufacturersName__c',
        'VRNA__Vehicle_ModelName__c',
        'VRNA__Vehicle_WeeksPerMonthCount__c',
        'VRNA__Vehicle_DrivenOneWayMileCount__c',
        //'VRNA__Vehicle_PurchaseDate__c',
        'VRNA__Vehicle_PerformanceCode__c',
        'VRNA__Vehicle_UseCode__c',
        'VRNA__Vehicle_VINIdentifier__c',
        'VRNA__Vehicle_ModelYear__c'
    };

    public static List<VRNA__PL_Vehicle__c> getVehicleById(List<String> sfFields, Id vehicleId){
        if(sfFields != null && !sfFields.isEmpty()) {
            fieldList.addAll(sfFields);
        }
        String query = 'SELECT ' + String.join((Iterable<String>)fieldList, ',') + ' FROM VRNA__PL_Vehicle__c';
        query += ' WHERE Id = \'' + vehicleId + '\'';
        return queryData(query);
    }
    
    public static List<VRNA__PL_Vehicle__c> getVehiclesByIds(List<String> sfFields, Set<Id> vehicleIds){
        if(sfFields != null && !sfFields.isEmpty()) {
            fieldList.addAll(sfFields);
        }
        String query = 'SELECT ' + String.join((Iterable<String>)fieldList, ',') + ' FROM VRNA__PL_Vehicle__c';
        query += ' WHERE Id IN (\''+String.join(vehicleIds, '\'),(\'') + '\')';
        return queryData(query);
    }

    public static List<VRNA__PL_Vehicle__c> getVehiclesForPolicy(List<String> sfFields, Id policyId){
        if(sfFields != null && !sfFields.isEmpty()) {
            fieldList.addAll(sfFields);
        }
        String query = 'SELECT ' + String.join((Iterable<String>)fieldList, ',') + ' FROM VRNA__PL_Vehicle__c';
        query += ' WHERE VRNA__Policy__c = \'' + policyId + '\'';
        return queryData(query);
    }

    static List<VRNA__PL_Vehicle__c> queryData(String query){
        if(Test.isRunningTest() && mockedData != null){
            return mockedData;
        }
        return Database.query(query);
    }
}