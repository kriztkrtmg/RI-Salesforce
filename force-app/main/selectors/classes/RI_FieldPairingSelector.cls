@SuppressWarnings( 'PMD.ApexSOQLInjection' )
public without sharing class RI_FieldPairingSelector {
    
    static List<String> fieldList = new List<String>{
        'Id',
        'Object_1__c',
        'Object_2__c',
        'Field_1__c',
        'Field_2__c',
        'Format__c'
    };

    public static List<Field_Pairing__mdt> getFieldPairingsForAssetType(String objectType){
        
        String query = 'SELECT ' + String.join(fieldList, ',') + ' FROM Field_Pairing__mdt';
        query += ' WHERE Object_1__c = \'' + objectType + '\'';
        
        return queryData(query, objectType);
    }

    static List<Field_Pairing__mdt> queryData(String query, String objectType){

        if(Test.isRunningTest()){
            return RI_TestUtility.mockFieldPairingData(objectType);
        }

        return Database.query(query);
    }
    
}