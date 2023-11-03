@SuppressWarnings( 'PMD.ApexSOQLInjection')
public with sharing class RI_AssetSelector {
    @TestVisible
    static List<Asset> mockedData;
    static Set<String> fieldList = new Set<String>{
        'Id',
        'CreatedDate',
        'Name'
    };

    public static List<Asset> getAssetsForAccountId(Id accountId){
        String query = 'SELECT ' + String.join(fieldList, ',') + ' FROM Asset';
        query += ' WHERE AccountId = \'' + accountId + '\'';
        return queryData(query);
    }

    static List<Asset> queryData(String query){
        if(Test.isRunningTest() && mockedData != null){
            return mockedData;
        }
        return Database.query(query);
    }
}