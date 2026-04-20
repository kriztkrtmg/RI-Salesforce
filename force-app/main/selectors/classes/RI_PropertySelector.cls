@SuppressWarnings( 'PMD.ApexSOQLInjection')
public with sharing class RI_PropertySelector {
    @TestVisible
    static List<Property__c> mockedData = new List<Property__c>{new Property__c()};
    
    static List<String> fieldList = new List<String>{
        'Id',
        'Property_Street__c',
        'Property_State__c',
        'Property_Postal_Code__c',
        'Property_Country__c',
        'Property_City__c',
        'Property_County__c',
        'Latitude_Longitude__c',
        'Account__c',
        'CreatedDate',
        'Lookup_Source__c',
        'Unique_Key__c'
    };
    
    public static List<Property__c> getPropertiesForAccount(Id accountId){
        String query = 'SELECT ' + String.join(fieldList, ',') + ' FROM Property__c';
        query += ' WHERE Account__c = \'' + accountId + '\' ORDER BY LastModifiedDate DESC';
        return queryData(query);
    }

    public static List<Property__c> getPropertyByIds(List<Id> propertyIds) {
        String query = 'SELECT ' + String.join(fieldList, ',') + ' FROM Property__c';
        query += ' WHERE Id IN (\'' + String.join(propertyIds, '\',\'') + '\')';
        return queryData(query);
    }

    public static List<Property__c> getPropertiesForUniqueKey(String uniqueKey, Id accountId){
        String query = 'SELECT ' + String.join(fieldList, ',') + ' FROM Property__c';
        query += ' WHERE Account__c =\'' + accountId + '\' AND Unique_Key__c = \'' + uniqueKey +'\' ORDER BY LastModifiedDate DESC';
        return queryData(query);
    }

    /**
     * Overloads that accept caller-supplied SObject fields (from Quote_Field_Definition__mdt.SF_Field__c),
     * union'd with the static base fields. Lets prefill fetch the fields a specific question set needs
     * without bloating the static list. Matches the RI_VehicleSelector / RI_DriverSelector pattern.
     */
    public static List<Property__c> getPropertyByIds(List<String> sfFields, List<Id> propertyIds) {
        String query = 'SELECT ' + String.join(combineFields(sfFields), ',') + ' FROM Property__c';
        query += ' WHERE Id IN (\'' + String.join(propertyIds, '\',\'') + '\')';
        return queryData(query);
    }

    public static List<Property__c> getPropertiesForUniqueKey(List<String> sfFields, String uniqueKey, Id accountId){
        String query = 'SELECT ' + String.join(combineFields(sfFields), ',') + ' FROM Property__c';
        query += ' WHERE Account__c = \'' + accountId + '\' AND Unique_Key__c = \'' + uniqueKey + '\' ORDER BY LastModifiedDate DESC';
        return queryData(query);
    }

    static List<String> combineFields(List<String> extraFields){
        Set<String> combined = new Set<String>(fieldList);
        if(extraFields != null){
            for(String f : extraFields){
                if(String.isNotBlank(f)){
                    combined.add(f);
                }
            }
        }
        return new List<String>(combined);
    }

    static List<Property__c> queryData(String query){
        if(Test.isRunningTest() && mockedData != null){
            return mockedData;
        }
        return Database.query(query);
    }
}