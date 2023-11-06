@SuppressWarnings( 'PMD.ApexSOQLInjection')
public with sharing class RI_ScheduleSelector {
    @TestVisible
    static List<VRNA__PL_Schedule__c> mockedData;
    static Set<String> fieldList = new Set<String>{
        'Id',
        'CreatedDate',
        'Name',
        'RecordType.Name'
    };

    public RI_ScheduleSelector addFields(List<String> fields){
        this.fieldList.addAll(fields);
        return this;
    }

    public static List<VRNA__PL_Schedule__c> getSchedulesForAccount(Id accountId){
        String query = 'SELECT ' + String.join(fieldList, ',') + ' FROM VRNA__PL_Schedule__c';
        query += ' WHERE VRNA__Policy__r.VRNA__Account__c = \'' + accountId + '\'';
        return queryData(query);
    }

    static List<VRNA__PL_Schedule__c> queryData(String query){
        if(Test.isRunningTest() && mockedData != null){
            return mockedData;
        }
        return Database.query(query);
    }
}