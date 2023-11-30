@SuppressWarnings( 'PMD.ApexSOQLInjection')
public with sharing class RI_AgencyMemberSelector {
    @TestVisible
    List<Agency_Member__c> mockedData;
    String query = '';
    Set<String> fieldList = new Set<String>{
        'Id',
        'CreatedDate',
        'User__c',
        'Agency_Member_Role__c',
        'Employee_record_Account__c',
        'Primary_Producer__c',
        'Agency__c',
        'Agency__r.Agency_Type__c',
        'Agency__r.Agency_Status__c'
    };

    public RI_AgencyMemberSelector addField(String singleField){
        this.fieldList.add(singleField);
        return this;
    }
    public RI_AgencyMemberSelector addFields(List<String> moreFields){
        this.fieldList.addAll(moreFields);
        return this;
    }
    public RI_AgencyMemberSelector getMembersByUserIds(List<Id> userIds){
        this.query = 'SELECT ' + String.join(fieldList, ',') + ' FROM Agency_Member__c WHERE User__c IN (\'' +String.join(userIds, '\'),(\'')+ '\')';
        return this;
    }
    public RI_AgencyMemberSelector getMembersByAgencyIds(List<Id> agencyIds){
        this.query = 'SELECT ' + String.join(fieldList, ',') + ' FROM Agency_Member__c WHERE Agency__c IN (\'' +String.join(agencyIds, '\'),(\'')+ '\')';
        return this;
    }
    public RI_AgencyMemberSelector getMembersByAgencyId(Id agencyId){
        this.query = 'SELECT ' + String.join(fieldList, ',') + ' FROM Agency_Member__c WHERE Agency__c = \'' + agencyId + '\'' ;
        return this;
    }
    //This should be a bit more generic if we were following the builder pattern properly.
    //But this will work for now.
    public RI_AgencyMemberSelector getHiveManagersByAgencyIds(List<Id> agencyIds){
        this.query = 'SELECT ' + String.join(fieldList, ',') + ' FROM Agency_Member__c WHERE Agency_Member_Role__c = \'Hive Manager\' AND Agency__c IN (\'' +String.join(agencyIds, '\'),(\'')+ '\')';
        return this;
    }

    public List<Agency_Member__c> queryData(){
        if(Test.isRunningTest() && mockedData != null){
            return mockedData;
        }
        return Database.query(this.query);
    }
}