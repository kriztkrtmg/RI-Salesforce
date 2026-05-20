@SuppressWarnings( 'PMD.ApexSOQLInjection')
public with sharing class RI_VehicleSelector {
    @TestVisible
    static List<Vehicle__c> mockedData;
    static Set<String> fieldList = new Set<String>{
        'Id',
        'VIN__c',
        'Make__c',
        'Model__c',
        'Year__c',
        'Anti_Lock_Brakes__c',
        'Prior_Damage__c',
        'Transportation_Network_Company__c',
        'Daytime_Running_Lights__c',
        'Vehicle_Performance__c',
        //'Passive_Restraints__c',
        'Parking_Garage__c',
        'Used_For_Delivery__c',
        'Annual_Mileage__c',
        'Modification_Cost_Amount__c',
        'Purchase_Date__c',
        'Vehicle_Usage_Code__c',
        'Vehicle_Telematics__c',
        //'Purchase_Price__c',
        'Ownership_Type__c',
        'Ride_Share_Indicator__c',
        'New_Vehicle_Indicator__c',
        'Unique_Key__c',
        'One_Way_Distance__c',
        'Model_Code__c',
        'Name',
        'CreatedDate',
        'AntiTheft__c',
        'Multi_car_Discount__c',
        'New_Cost_Amount__c',
        'AntiLock__c',
        'Lookup_Source__c'
    };


    public static List<Vehicle__c> getVehicleById(List<String> sfFields, Id vehicleId){
        if(sfFields != null && !sfFields.isEmpty()) {
            fieldList.addAll(sfFields);
        }
        String query = 'SELECT ' + String.join((Iterable<String>)fieldList, ',') + ' FROM Vehicle__c';
        query += ' WHERE Id = \'' + vehicleId + '\'';
        return queryData(query);
    }

    public static List<Vehicle__c> getVehiclesForAccount(List<String> sfFields, Id accountId){
        if(sfFields != null && !sfFields.isEmpty()) {
            fieldList.addAll(sfFields);
        }
        String query = 'SELECT ' + String.join((Iterable<String>)fieldList, ',') + ' FROM Vehicle__c';
        query += ' WHERE Account__c = \'' + accountId + '\'';
        return queryData(query);
    }

    static List<Vehicle__c> queryData(String query){
        if(Test.isRunningTest() && mockedData != null){
            return mockedData;
        }
        return Database.query(query);
    }
}