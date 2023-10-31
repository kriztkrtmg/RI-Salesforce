@SuppressWarnings( 'PMD.ApexSOQLInjection' )
public without sharing class RI_FieldPairingSelector {
    @TestVisible
    static List<Field_Pairing__mdt> mockedData;
    static List<String> fieldList = new List<String>{
        'Id',
        'Object_1__c',
        'Object_2__c',
        'Field_1__c',
        'Field_2__c'
    };

    public static List<Field_Pairing__mdt> getFieldPairingsForObject(String objectType){
        String query = 'SELECT ' + String.join(fieldList, ',') + ' FROM Field_Pairing__mdt';
        query += ' WHERE Object_1__c = \'' + objectType + '\' OR Object_2__c = \''+ objectType +'\'';
        return queryData(query);
    }

    static List<Field_Pairing__mdt> queryData(String query){
        if(Test.isRunningTest()){
            return mockedData;
        }
        return Database.query(query);
    }
}