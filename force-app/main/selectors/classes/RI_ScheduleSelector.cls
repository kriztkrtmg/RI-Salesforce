@SuppressWarnings( 'PMD.ApexSOQLInjection')
public with sharing class RI_ScheduleSelector {
    @TestVisible
    List<VRNA__PL_Schedule__c> mockedData;
    String qry = '';
    Set<String> fieldList = new Set<String>{
        'Id',
        'CreatedDate',
        'Name',
        'PL_Property_Assets__c',
        'PL_Driver_Assets__c',
        'RecordType.Name',
        'VRNA__Policy__r.VRNA__Account__c'
    };

    public RI_ScheduleSelector addFields(List<String> fields){
        this.fieldList.addAll(fields);
        return this;
    }

    public RI_ScheduleSelector getScheduleById(Id scheduleId){
        this.qry = 'SELECT ' + String.join(fieldList, ',') + ' FROM VRNA__PL_Schedule__c WHERE Id = \'' + scheduleId + '\'';
        return this;
    }

    public RI_ScheduleSelector getSchedulesByIds(Set<Id> ids){
        this.qry = 'SELECT ' + String.join(fieldList, ',') + ' FROM VRNA__PL_Schedule__c WHERE Id IN (\''+String.join(ids, '\'),(\'') + '\')';
        return this;
    }

    public RI_ScheduleSelector getSchedulesForAccount(Id accountId){
        this.qry = 'SELECT ' + String.join(fieldList, ',') + ' FROM VRNA__PL_Schedule__c WHERE VRNA__Policy__r.VRNA__Account__c = \'' + accountId + '\'';
        return this;
    }
    public RI_ScheduleSelector getSchedulesForPolicy(Id policyId){
        this.query = 'SELECT ' + String.join(fieldList, ',') + ' FROM VRNA__PL_Schedule__c WHERE VRNA__Policy__c = \'' + policyId + '\'' ;
        return this;
    }
    public List<VRNA__PL_Schedule__c> queryData(){
        if(Test.isRunningTest() && mockedData != null){
            return mockedData;
        }
        return Database.query(this.qry);
    }
}